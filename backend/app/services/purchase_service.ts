import db from '@adonisjs/lucid/services/db'
import type { TransactionClientContract } from '@adonisjs/lucid/types/database'
import { DateTime } from 'luxon'
import Purchase from '#models/purchase'
import PurchaseItem from '#models/purchase_item'
import PurchasePayment from '#models/purchase_payment'
import RawMaterial from '#models/raw_material'
import Supplier from '#models/supplier'
import FactorySetting from '#models/factory_setting'
import AppError from '#exceptions/app_error'
import { fromPaise, money, multiply, toPaise } from '#helpers/money'
import { today } from '#helpers/dates'

type Trx = TransactionClientContract

export type PurchaseItemInput = {
  raw_material_id: string
  quantity: number
  unit_price?: number
}

export type PurchaseInput = {
  supplier_id?: string
  new_supplier?: { name: string; phone?: string | null; address?: string | null }
  purchase_date?: string
  items: PurchaseItemInput[]
  transport_charge?: number
  discount?: number
  tax_percent?: number
  notes?: string | null
}

export type PurchasePaymentInput = {
  amount: number
  payment_date?: string
  method?: string
  note?: string | null
}

/**
 * Raw material purchase rules (05-Backend-Schema §4.4, 07-API §13). Like sales
 * but with no bookings, deliveries, status or cancel. Every change runs in
 * one transaction and ends with recalculate().
 */
export default class PurchaseService {
  static async create(
    input: PurchaseInput & { payment?: Omit<PurchasePaymentInput, 'payment_date'> },
    userId: string | null
  ) {
    return db.transaction(async (trx) => {
      const purchaseDate = input.purchase_date ?? today()
      const supplierId = await this.resolveSupplier(input, userId, trx)

      const purchase = new Purchase()
      purchase.useTransaction(trx)
      purchase.merge({
        supplierId,
        purchaseDate,
        transportCharge: money(input.transport_charge),
        discount: money(input.discount),
        taxPercent: money(input.tax_percent),
        notes: input.notes ?? null,
        createdBy: userId,
      })
      purchase.purchaseNo = await this.nextPurchaseNo(trx)
      await purchase.save()

      await this.replaceItems(purchase, input.items, trx)

      if (input.payment) {
        await PurchasePayment.create(
          {
            purchaseId: purchase.id,
            amount: money(input.payment.amount),
            paymentDate: purchaseDate,
            method: input.payment.method ?? 'cash',
            note: input.payment.note ?? null,
            createdBy: userId,
          },
          { client: trx }
        )
      }

      await this.recalculate(purchase, trx)
      return purchase.id
    })
  }

  static async update(purchase: Purchase, input: PurchaseInput, userId: string | null) {
    return db.transaction(async (trx) => {
      purchase.useTransaction(trx)
      const purchaseDate = input.purchase_date ?? purchase.purchaseDate

      const firstPayment = await PurchasePayment.query({ client: trx })
        .where('purchase_id', purchase.id)
        .orderBy('payment_date', 'asc')
        .first()
      if (firstPayment && purchaseDate > firstPayment.paymentDate) {
        throw AppError.validation('purchase_date', 'purchases.date_after_payment')
      }

      const supplierId = await this.resolveSupplier(input, userId, trx)
      purchase.merge({
        supplierId,
        purchaseDate,
        transportCharge: money(input.transport_charge),
        discount: money(input.discount),
        taxPercent: money(input.tax_percent),
        notes: input.notes ?? null,
      })
      await purchase.save()

      await this.replaceItems(purchase, input.items, trx)
      await this.recalculate(purchase, trx)
      return purchase.id
    })
  }

  static async addPayment(purchase: Purchase, input: PurchasePaymentInput, userId: string | null) {
    if (toPaise(input.amount) > toPaise(purchase.dueAmount)) {
      throw new AppError('purchases.payment_over_due', 400, null, { due: purchase.dueAmount })
    }
    const paymentDate = input.payment_date ?? today()
    if (paymentDate < purchase.purchaseDate) {
      throw new AppError('purchases.payment_before_purchase')
    }

    await db.transaction(async (trx) => {
      purchase.useTransaction(trx)
      await PurchasePayment.create(
        {
          purchaseId: purchase.id,
          amount: money(input.amount),
          paymentDate,
          method: input.method ?? 'cash',
          note: input.note ?? null,
          createdBy: userId,
        },
        { client: trx }
      )
      await this.recalculate(purchase, trx)
    })
  }

  static async deletePayment(purchase: Purchase, paymentId: string) {
    await db.transaction(async (trx) => {
      purchase.useTransaction(trx)
      const payment = await PurchasePayment.query({ client: trx })
        .where('id', paymentId)
        .where('purchase_id', purchase.id)
        .firstOrFail()
      await payment.delete()
      await this.recalculate(purchase, trx)
    })
  }

  static async softDelete(purchase: Purchase) {
    purchase.deletedAt = DateTime.now()
    await purchase.save()
  }

  /** Recomputes and stores all totals from items and payments. */
  static async recalculate(purchase: Purchase, trx: Trx) {
    const items = await PurchaseItem.query({ client: trx }).where('purchase_id', purchase.id)
    const payments = await PurchasePayment.query({ client: trx }).where('purchase_id', purchase.id)

    const subtotal = items.reduce((sum, item) => sum + toPaise(item.lineTotal), 0)
    // Tax is a percent of the amount after transport and discount.
    const taxable = subtotal + toPaise(purchase.transportCharge) - toPaise(purchase.discount)
    const tax = Math.round((taxable * Number(purchase.taxPercent || 0)) / 100)
    const total = taxable + tax
    const paid = payments.reduce((sum, payment) => sum + toPaise(payment.amount), 0)

    if (taxable < 0) {
      throw new AppError('purchases.discount_too_big')
    }
    if (paid > total) {
      throw new AppError('purchases.payments_over_total', 400, null, {
        paid: fromPaise(paid),
        total: fromPaise(total),
      })
    }

    const due = total - paid
    purchase.merge({
      subtotal: fromPaise(subtotal),
      taxAmount: fromPaise(Math.max(0, tax)),
      total: fromPaise(total),
      paidAmount: fromPaise(paid),
      dueAmount: fromPaise(due),
      paymentStatus: paid === 0 ? 'due' : due === 0 ? 'paid' : 'partial',
    })
    await purchase.save()
  }

  /**
   * PUR-000001, PUR-000002, … from the counter on the settings row. The row
   * stays locked until the transaction ends, so numbers never repeat.
   */
  private static async nextPurchaseNo(trx: Trx) {
    await FactorySetting.current()
    const settings = await FactorySetting.query({ client: trx })
      .orderBy('created_at')
      .forUpdate()
      .firstOrFail()
    settings.lastPurchaseNo += 1
    await settings.useTransaction(trx).save()
    return `${settings.purchasePrefix}${String(settings.lastPurchaseNo).padStart(6, '0')}`
  }

  /**
   * Replaces the items. The price defaults to the raw material's price, and
   * a snapshot of the name is stored on each line.
   */
  private static async replaceItems(purchase: Purchase, items: PurchaseItemInput[], trx: Trx) {
    await PurchaseItem.query({ client: trx }).where('purchase_id', purchase.id).delete()

    const materials = await RawMaterial.query({ client: trx }).whereIn(
      'id',
      items.map((item) => item.raw_material_id)
    )
    const byId = new Map(materials.map((material) => [material.id, material]))

    for (const input of items) {
      const material = byId.get(input.raw_material_id)!
      const unitPrice = money(input.unit_price ?? material.defaultPrice)
      const quantity = money(input.quantity)
      await PurchaseItem.create(
        {
          purchaseId: purchase.id,
          rawMaterialId: material.id,
          rawMaterialName: material.name,
          quantity,
          unitPrice,
          lineTotal: fromPaise(multiply(quantity, unitPrice)),
        },
        { client: trx }
      )
    }
  }

  /** Uses supplier_id, or creates new_supplier inline (phone must be free). */
  private static async resolveSupplier(input: PurchaseInput, userId: string | null, trx: Trx) {
    if (input.supplier_id) return input.supplier_id

    if (!input.new_supplier) {
      throw AppError.validation('supplier_id', 'purchases.select_supplier')
    }

    await Supplier.assertPhoneFree(input.new_supplier.phone, undefined, 'new_supplier.phone')
    const supplier = await Supplier.create(
      {
        name: input.new_supplier.name,
        phone: input.new_supplier.phone ?? null,
        address: input.new_supplier.address ?? null,
        isActive: true,
        createdBy: userId,
      },
      { client: trx }
    )
    return supplier.id
  }
}
