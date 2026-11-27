import db from '@adonisjs/lucid/services/db'
import type { TransactionClientContract } from '@adonisjs/lucid/types/database'
import { DateTime } from 'luxon'
import Sale from '#models/sale'
import SaleItem from '#models/sale_item'
import SalePayment from '#models/sale_payment'
import SaleDelivery from '#models/sale_delivery'
import SaleDeliveryItem from '#models/sale_delivery_item'
import Product from '#models/product'
import Customer from '#models/customer'
import FactorySetting from '#models/factory_setting'
import AppError from '#exceptions/app_error'
import { fromPaise, money, multiply, toPaise } from '#helpers/money'
import { today } from '#helpers/dates'

type Trx = TransactionClientContract

export type SaleItemInput = {
  product_id: string
  quantity: number
  unit_price?: number
}

export type SaleInput = {
  customer_id?: string
  new_customer?: { name: string; phone?: string | null; address?: string | null }
  sale_date?: string
  delivery_date?: string
  delivery_address?: string | null
  items: SaleItemInput[]
  transport_charge?: number
  discount?: number
  tax_percent?: number
  notes?: string | null
}

export type DeliveryInput = {
  delivered_date?: string
  note?: string | null
  items: { sale_item_id: string; quantity: number }[]
}

export type PaymentInput = {
  amount: number
  payment_date?: string
  method?: string
  note?: string | null
}

/**
 * All sale business rules (01-PRD §6.1–6.2, 05-Backend-Schema §4.1).
 * Every change runs in one transaction and ends with recalculate().
 */
export default class SaleService {
  static async create(
    input: SaleInput & {
      type: 'instant' | 'booking'
      payment?: Omit<PaymentInput, 'payment_date'>
    },
    userId: string | null
  ) {
    return db.transaction(async (trx) => {
      const saleDate = input.sale_date ?? today()
      const isBooking = input.type === 'booking'
      this.assertDeliveryDate(isBooking, saleDate, input.delivery_date)

      const customerId = await this.resolveCustomer(input, userId, trx)

      const sale = new Sale()
      sale.useTransaction(trx)
      sale.merge({
        type: input.type,
        status: isBooking ? 'booked' : 'delivered',
        customerId,
        saleDate,
        deliveryDate: isBooking ? input.delivery_date! : null,
        deliveredDate: isBooking ? null : saleDate,
        deliveryAddress: input.delivery_address ?? null,
        transportCharge: money(input.transport_charge),
        discount: money(input.discount),
        taxPercent: money(input.tax_percent),
        notes: input.notes ?? null,
        createdBy: userId,
      })
      await sale.save()

      sale.invoiceNo = await this.nextInvoiceNo(trx)
      await sale.save()

      await this.replaceItems(sale, input.items, trx)

      if (input.payment) {
        await SalePayment.create(
          {
            saleId: sale.id,
            amount: money(input.payment.amount),
            paymentDate: saleDate,
            method: input.payment.method ?? 'cash',
            note: input.payment.note ?? null,
            createdBy: userId,
          },
          { client: trx }
        )
      }

      await this.recalculate(sale, trx)
      return sale.id
    })
  }

  static async update(sale: Sale, input: SaleInput, userId: string | null) {
    if (sale.status === 'cancelled') {
      throw new AppError('sales.cancelled_not_editable')
    }

    return db.transaction(async (trx) => {
      sale.useTransaction(trx)
      const saleDate = input.sale_date ?? sale.saleDate
      const isBooking = sale.type === 'booking'
      this.assertDeliveryDate(
        isBooking,
        saleDate,
        input.delivery_date ?? sale.deliveryDate ?? undefined
      )

      if (isBooking) {
        const first = await SaleDelivery.query({ client: trx })
          .where('sale_id', sale.id)
          .orderBy('delivered_date', 'asc')
          .first()
        if (first && saleDate > first.deliveredDate) {
          throw AppError.validation('sale_date', 'sales.sale_after_delivery')
        }
      }

      const customerId = await this.resolveCustomer(input, userId, trx)

      sale.merge({
        customerId,
        saleDate,
        deliveryDate: isBooking ? (input.delivery_date ?? sale.deliveryDate) : null,
        // Instant sales are delivered on their sale date
        deliveredDate: isBooking ? sale.deliveredDate : saleDate,
        deliveryAddress: input.delivery_address ?? null,
        transportCharge: money(input.transport_charge),
        discount: money(input.discount),
        taxPercent: money(input.tax_percent),
        notes: input.notes ?? null,
      })
      await sale.save()

      await this.replaceItems(sale, input.items, trx)
      await this.recalculate(sale, trx)
      return sale.id
    })
  }

  static async addPayment(sale: Sale, input: PaymentInput, userId: string | null) {
    if (sale.status === 'cancelled') {
      throw new AppError('sales.payment_on_cancelled')
    }
    if (toPaise(input.amount) > toPaise(sale.dueAmount)) {
      throw new AppError('sales.payment_over_due', 400, null, { due: sale.dueAmount })
    }
    const paymentDate = input.payment_date ?? today()
    if (paymentDate < sale.saleDate) {
      throw new AppError('sales.payment_before_sale')
    }

    await db.transaction(async (trx) => {
      sale.useTransaction(trx)
      await SalePayment.create(
        {
          saleId: sale.id,
          amount: money(input.amount),
          paymentDate,
          method: input.method ?? 'cash',
          note: input.note ?? null,
          createdBy: userId,
        },
        { client: trx }
      )
      await this.recalculate(sale, trx)
    })
  }

  static async deletePayment(sale: Sale, paymentId: string) {
    await db.transaction(async (trx) => {
      sale.useTransaction(trx)
      const payment = await SalePayment.query({ client: trx })
        .where('id', paymentId)
        .where('sale_id', sale.id)
        .firstOrFail()
      await payment.delete()
      await this.recalculate(sale, trx)
    })
  }

  /**
   * Records one delivery of a booking (some or all of what is left). The
   * booking becomes delivered when every item is fully delivered.
   */
  static async addDelivery(sale: Sale, input: DeliveryInput, userId: string | null) {
    const deliveredDate = this.assertCanDeliver(sale, input.delivered_date)
    return db.transaction(async (trx) => {
      sale.useTransaction(trx)
      await this.lock(sale, trx)
      const id = await this.createDelivery(
        sale,
        deliveredDate,
        input.note ?? null,
        input.items,
        userId,
        trx
      )
      await this.recalculate(sale, trx)
      return id
    })
  }

  static async deleteDelivery(sale: Sale, deliveryId: string) {
    if (sale.status === 'cancelled') {
      throw new AppError('sales.cancelled_not_editable')
    }
    await db.transaction(async (trx) => {
      sale.useTransaction(trx)
      const delivery = await SaleDelivery.query({ client: trx })
        .where('id', deliveryId)
        .where('sale_id', sale.id)
        .firstOrFail()
      await delivery.delete()
      await this.recalculate(sale, trx)
    })
  }

  /** Delivers everything that is still left, in one delivery. */
  static async deliver(sale: Sale, deliveredDate?: string, userId: string | null = null) {
    const date = this.assertCanDeliver(sale, deliveredDate)
    await db.transaction(async (trx) => {
      sale.useTransaction(trx)
      await this.lock(sale, trx)
      const items = await SaleItem.query({ client: trx }).where('sale_id', sale.id).orderBy('id')
      const rest = items
        .map((item) => ({
          sale_item_id: item.id,
          quantity: (toPaise(item.quantity) - toPaise(item.deliveredQuantity)) / 100,
        }))
        .filter((line) => line.quantity > 0)
      await this.createDelivery(sale, date, null, rest, userId, trx)
      await this.recalculate(sale, trx)
    })
  }

  /**
   * Ends a booking with what was delivered: undelivered quantities are
   * removed from the bill and the booking becomes delivered.
   */
  static async closeBooking(sale: Sale) {
    if (sale.type !== 'booking' || sale.status !== 'booked') {
      throw new AppError('sales.close_only_booked')
    }
    await db.transaction(async (trx) => {
      sale.useTransaction(trx)
      await this.lock(sale, trx)
      const items = await SaleItem.query({ client: trx }).where('sale_id', sale.id)
      if (!items.some((item) => toPaise(item.deliveredQuantity) > 0)) {
        throw new AppError('sales.close_nothing_delivered')
      }
      for (const item of items) {
        item.useTransaction(trx)
        const delivered = toPaise(item.deliveredQuantity)
        if (delivered === 0) {
          await item.delete()
        } else if (delivered < toPaise(item.quantity)) {
          item.quantity = fromPaise(delivered)
          item.lineTotal = fromPaise(multiply(item.quantity, item.unitPrice))
          await item.save()
        }
      }
      await this.recalculate(sale, trx)
    })
  }

  static async cancel(sale: Sale) {
    if (sale.status !== 'booked') {
      throw new AppError('sales.cancel_only_booked')
    }
    if (toPaise(sale.paidAmount) > 0) {
      throw new AppError('sales.cancel_has_payments')
    }
    const delivery = await SaleDelivery.query().where('sale_id', sale.id).first()
    if (delivery) {
      throw new AppError('sales.cancel_has_deliveries')
    }
    sale.merge({ status: 'cancelled', cancelledAt: DateTime.now() })
    await sale.save()
  }

  static async softDelete(sale: Sale) {
    sale.deletedAt = DateTime.now()
    await sale.save()
  }

  /**
   * Recomputes and stores all totals from items, deliveries and payments.
   *
   * Bookings: each item's delivered quantity is the sum of its deliveries,
   * each delivery's amount is its share of the total (with tax), and the
   * status follows the deliveries (delivered when everything is delivered).
   */
  static async recalculate(sale: Sale, trx: Trx) {
    const items = await SaleItem.query({ client: trx }).where('sale_id', sale.id).orderBy('id')
    const payments = await SalePayment.query({ client: trx }).where('sale_id', sale.id)
    const deliveries = await SaleDelivery.query({ client: trx })
      .where('sale_id', sale.id)
      .orderBy('delivered_date', 'asc')
      .orderBy('id', 'asc')
    const deliveryItems = deliveries.length
      ? await SaleDeliveryItem.query({ client: trx }).whereIn(
          'sale_delivery_id',
          deliveries.map((delivery) => delivery.id)
        )
      : []

    const isBooking = sale.type === 'booking'
    const itemById = new Map(items.map((item) => [item.id, item]))

    // Delivered quantity and value, per item and per delivery.
    const deliveredQty = new Map<string, number>()
    const deliveryValue = new Map<string, number>()
    for (const line of deliveryItems) {
      const item = itemById.get(line.saleItemId)
      if (!item) continue
      const lineTotal = fromPaise(multiply(line.quantity, item.unitPrice))
      if (toPaise(line.lineTotal) !== toPaise(lineTotal)) {
        line.useTransaction(trx)
        line.lineTotal = lineTotal
        await line.save()
      }
      deliveredQty.set(item.id, (deliveredQty.get(item.id) ?? 0) + toPaise(line.quantity))
      deliveryValue.set(
        line.saleDeliveryId,
        (deliveryValue.get(line.saleDeliveryId) ?? 0) + toPaise(lineTotal)
      )
    }

    for (const item of items) {
      const delivered = isBooking ? (deliveredQty.get(item.id) ?? 0) : toPaise(item.quantity)
      if (toPaise(item.deliveredQuantity) !== delivered || item.deliveredQuantity === undefined) {
        item.useTransaction(trx)
        item.deliveredQuantity = fromPaise(delivered)
        await item.save()
      }
    }

    const subtotal = items.reduce((sum, item) => sum + toPaise(item.lineTotal), 0)
    // Tax is a percent of the amount after transport and discount.
    const taxable = subtotal + toPaise(sale.transportCharge) - toPaise(sale.discount)
    const tax = Math.round((taxable * Number(sale.taxPercent || 0)) / 100)
    const total = taxable + tax
    const paid = payments.reduce((sum, payment) => sum + toPaise(payment.amount), 0)

    if (taxable < 0) {
      throw new AppError('sales.discount_too_big')
    }
    if (paid > total) {
      throw new AppError('sales.payments_over_total', 400, null, {
        paid: fromPaise(paid),
        total: fromPaise(total),
      })
    }

    const allDelivered =
      items.length > 0 &&
      items.every((item) => toPaise(item.deliveredQuantity) >= toPaise(item.quantity))

    // Each delivery's share of the total: cumulative rounding, so the
    // amounts always add up to the delivered part of the total.
    let cumulativeValue = 0
    let allocated = 0
    for (const [index, delivery] of deliveries.entries()) {
      cumulativeValue += deliveryValue.get(delivery.id) ?? 0
      let upTo: number
      if (subtotal > 0) {
        upTo = Math.round((total * cumulativeValue) / subtotal)
      } else {
        upTo = allDelivered && index === deliveries.length - 1 ? total : 0
      }
      const amount = fromPaise(upTo - allocated)
      allocated = upTo
      if (toPaise(delivery.amount) !== toPaise(amount)) {
        delivery.useTransaction(trx)
        delivery.amount = amount
        await delivery.save()
      }
    }

    if (isBooking && sale.status !== 'cancelled' && items.length > 0) {
      sale.merge(
        allDelivered
          ? {
              status: 'delivered',
              deliveredDate: deliveries.at(-1)?.deliveredDate ?? sale.saleDate,
            }
          : { status: 'booked', deliveredDate: null }
      )
    }

    const due = total - paid
    sale.merge({
      subtotal: fromPaise(subtotal),
      taxAmount: fromPaise(Math.max(0, tax)),
      total: fromPaise(total),
      paidAmount: fromPaise(paid),
      dueAmount: fromPaise(due),
      paymentStatus: paid === 0 ? 'due' : due === 0 ? 'paid' : 'partial',
    })
    await sale.save()
  }

  /**
   * INV-000001, INV-000002, … from the counter on the settings row. The row
   * stays locked until the sale transaction ends, so two sales saved at the
   * same moment never get the same number.
   */
  private static async nextInvoiceNo(trx: Trx) {
    await FactorySetting.current()
    const settings = await FactorySetting.query({ client: trx })
      .orderBy('created_at')
      .forUpdate()
      .firstOrFail()
    settings.lastInvoiceNo += 1
    await settings.useTransaction(trx).save()
    return `${settings.invoicePrefix}${String(settings.lastInvoiceNo).padStart(6, '0')}`
  }

  /**
   * Saves the items. The price defaults to the product's price, and a
   * snapshot of the name and price is stored on each line. Lines are matched
   * to the existing items by product, so deliveries keep their items; a
   * booking item can't go below what was already delivered.
   */
  private static async replaceItems(sale: Sale, items: SaleItemInput[], trx: Trx) {
    const isBooking = sale.type === 'booking'
    const existing = await SaleItem.query({ client: trx }).where('sale_id', sale.id).orderBy('id')

    const products = await Product.query({ client: trx }).whereIn(
      'id',
      items.map((item) => item.product_id)
    )
    const byId = new Map(products.map((product) => [product.id, product]))
    const used = new Set<string>()

    for (const input of items) {
      const product = byId.get(input.product_id)!
      const unitPrice = money(input.unit_price ?? product.defaultPrice)
      const quantity = money(input.quantity)

      let item = existing.find((row) => !used.has(row.id) && row.productId === product.id)
      if (item) {
        used.add(item.id)
        if (isBooking && toPaise(quantity) < toPaise(item.deliveredQuantity)) {
          throw new AppError('sales.quantity_below_delivered', 400, null, {
            product: item.productName,
            delivered: String(Number(item.deliveredQuantity)),
          })
        }
      } else {
        item = new SaleItem()
      }

      item.useTransaction(trx)
      item.merge({
        saleId: sale.id,
        productId: product.id,
        productName: product.name,
        quantity,
        unitPrice,
        lineTotal: fromPaise(multiply(quantity, unitPrice)),
      })
      await item.save()
    }

    for (const row of existing.filter((item) => !used.has(item.id))) {
      if (isBooking && toPaise(row.deliveredQuantity) > 0) {
        throw new AppError('sales.item_has_deliveries', 400, null, { product: row.productName })
      }
      await row.useTransaction(trx).delete()
    }
  }

  /** Locks the sale row until the transaction ends (one change at a time). */
  private static async lock(sale: Sale, trx: Trx) {
    await Sale.query({ client: trx }).where('id', sale.id).forUpdate().first()
  }

  private static assertCanDeliver(sale: Sale, date?: string) {
    if (sale.type !== 'booking' || sale.status !== 'booked') {
      throw new AppError('sales.deliver_only_booked')
    }
    const deliveredDate = date ?? today()
    if (deliveredDate < sale.saleDate) {
      throw new AppError('sales.delivered_before_booking')
    }
    return deliveredDate
  }

  /** Creates a delivery and its lines (zero lines are skipped). */
  private static async createDelivery(
    sale: Sale,
    deliveredDate: string,
    note: string | null,
    lines: DeliveryInput['items'],
    userId: string | null,
    trx: Trx
  ) {
    const items = await SaleItem.query({ client: trx }).where('sale_id', sale.id)
    const byId = new Map(items.map((item) => [item.id, item]))

    const toSave: { item: SaleItem; quantity: string }[] = []
    for (const line of lines) {
      const item = byId.get(line.sale_item_id)
      if (!item) {
        throw new AppError('sales.delivery_item_not_in_sale')
      }
      const quantity = toPaise(line.quantity)
      if (quantity === 0) continue
      const remaining = toPaise(item.quantity) - toPaise(item.deliveredQuantity)
      if (quantity > remaining) {
        throw new AppError('sales.delivery_over_remaining', 400, null, {
          product: item.productName,
          remaining: String(Math.max(0, remaining) / 100),
        })
      }
      toSave.push({ item, quantity: fromPaise(quantity) })
    }
    if (toSave.length === 0) {
      throw new AppError('sales.delivery_empty')
    }

    const delivery = await SaleDelivery.create(
      { saleId: sale.id, deliveredDate, amount: '0.00', note, createdBy: userId },
      { client: trx }
    )
    for (const { item, quantity } of toSave) {
      await SaleDeliveryItem.create(
        {
          saleDeliveryId: delivery.id,
          saleItemId: item.id,
          quantity,
          lineTotal: fromPaise(multiply(quantity, item.unitPrice)),
        },
        { client: trx }
      )
    }
    return delivery.id
  }

  /**
   * Uses customer_id, or creates new_customer inline (phone must be free).
   */
  private static async resolveCustomer(input: SaleInput, userId: string | null, trx: Trx) {
    if (input.customer_id) return input.customer_id

    if (!input.new_customer) {
      throw AppError.validation('customer_id', 'sales.select_customer')
    }

    await Customer.assertPhoneFree(input.new_customer.phone, undefined, 'new_customer.phone')
    const customer = await Customer.create(
      {
        name: input.new_customer.name,
        phone: input.new_customer.phone ?? null,
        address: input.new_customer.address ?? null,
        isActive: true,
        createdBy: userId,
      },
      { client: trx }
    )
    return customer.id
  }

  private static assertDeliveryDate(isBooking: boolean, saleDate: string, deliveryDate?: string) {
    if (!isBooking) return
    if (!deliveryDate) {
      throw AppError.validation('delivery_date', 'sales.delivery_date_required')
    }
    if (deliveryDate < saleDate) {
      throw AppError.validation('delivery_date', 'sales.delivery_before_sale')
    }
  }
}
