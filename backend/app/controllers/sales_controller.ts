import type { HttpContext } from '@adonisjs/core/http'
import type { ModelQueryBuilderContract } from '@adonisjs/lucid/types/model'
import Sale from '#models/sale'
import Customer from '#models/customer'
import SaleService from '#services/sale_service'
import { created, ok, paginated } from '#helpers/api_response'
import { today } from '#helpers/dates'
import { DEFAULT_LIMIT } from '#validators/rules'
import {
  addDeliveryValidator,
  createSaleValidator,
  deliverSaleValidator,
  listSalesValidator,
  paginationValidator,
  salePaymentValidator,
  updateSaleValidator,
} from '#validators/sale'

type SaleQuery = ModelQueryBuilderContract<typeof Sale>

export default class SalesController {
  /**
   * GET /sales?page&limit&search&type&status&from&to
   * status: paid | partial | due (delivered sales by payment) or booked | delivered | cancelled
   */
  async index({ request, response }: HttpContext) {
    const {
      page = 1,
      limit = DEFAULT_LIMIT,
      search,
      type,
      status,
      from,
      to,
    } = await request.validateUsing(listSalesValidator)

    const query = this.listQuery()
      .if(type, (q) => q.where('sales.type', type!))
      .if(from, (q) => q.where('sales.sale_date', '>=', from!))
      .if(to, (q) => q.where('sales.sale_date', '<=', to!))
      .if(search, (q) => {
        q.where((sub) => {
          sub.where('sales.invoice_no', 'like', `%${search}%`).orWhereHas('customer', (c) => {
            c.where('name', 'like', `%${search}%`).orWhere('phone', 'like', `%${search}%`)
          })
        })
      })

    if (status === 'paid' || status === 'partial' || status === 'due') {
      query.where('sales.status', 'delivered').where('sales.payment_status', status)
    } else if (status) {
      query.where('sales.status', status)
    }

    const sales = await query
      .orderBy('sales.sale_date', 'desc')
      .orderBy('sales.id', 'desc')
      .paginate(page, limit)

    return paginated(response, sales, 'sales.list')
  }

  /**
   * GET /sales/upcoming-deliveries: booked sales by delivery date (overdue first).
   */
  async upcoming({ request, response }: HttpContext) {
    const { page = 1, limit = DEFAULT_LIMIT } = await request.validateUsing(paginationValidator)
    const sales = await this.listQuery()
      .where('sales.status', 'booked')
      .orderBy('sales.delivery_date', 'asc')
      .orderBy('sales.id', 'asc')
      .paginate(page, limit)

    const now = today()
    return paginated(response, sales, 'sales.upcoming', {
      map: (sale) => ({ ...sale.serialize(), is_overdue: (sale.deliveryDate ?? now) < now }),
    })
  }

  /**
   * GET /customers/:id/sales
   */
  async byCustomer({ params, request, response }: HttpContext) {
    const customer = await Customer.findOrFail(params.id)
    const { page = 1, limit = DEFAULT_LIMIT } = await request.validateUsing(paginationValidator)
    const sales = await this.listQuery()
      .where('sales.customer_id', customer.id)
      .orderBy('sales.sale_date', 'desc')
      .orderBy('sales.id', 'desc')
      .paginate(page, limit)
    return paginated(response, sales, 'customers.sales_list')
  }

  async store({ auth, request, response }: HttpContext) {
    const data = await request.validateUsing(createSaleValidator)
    const id = await SaleService.create(data, auth.getUserOrFail().id)
    return created(response, await this.detail(id), 'sales.saved')
  }

  async show({ params, response }: HttpContext) {
    return ok(response, await this.detail(params.id), 'sales.fetched')
  }

  async update({ auth, params, request, response }: HttpContext) {
    const sale = await this.find(params.id)
    const data = await request.validateUsing(updateSaleValidator)
    await SaleService.update(sale, data, auth.getUserOrFail().id)
    return ok(response, await this.detail(sale.id), 'sales.updated')
  }

  async destroy({ params, response }: HttpContext) {
    const sale = await this.find(params.id)
    await SaleService.softDelete(sale)
    return ok(response, null, 'sales.deleted')
  }

  /** POST /sales/:id/deliver: delivers everything left as one delivery. */
  async deliver({ auth, params, request, response }: HttpContext) {
    const sale = await this.find(params.id)
    const { delivered_date: deliveredDate } = await request.validateUsing(deliverSaleValidator)
    await SaleService.deliver(sale, deliveredDate, auth.getUserOrFail().id)
    return ok(response, await this.detail(sale.id), 'sales.delivered')
  }

  /** POST /sales/:id/deliveries: one (partial) delivery of a booking. */
  async addDelivery({ auth, params, request, response }: HttpContext) {
    const sale = await this.find(params.id)
    const data = await request.validateUsing(addDeliveryValidator)
    await SaleService.addDelivery(sale, data, auth.getUserOrFail().id)
    return ok(response, await this.detail(sale.id), 'sales.delivery_added')
  }

  async deleteDelivery({ params, response }: HttpContext) {
    const sale = await this.find(params.id)
    await SaleService.deleteDelivery(sale, params.deliveryId)
    return ok(response, await this.detail(sale.id), 'sales.delivery_removed')
  }

  /** POST /sales/:id/close: ends a booking at what was delivered (the bill shrinks). */
  async close({ params, response }: HttpContext) {
    const sale = await this.find(params.id)
    await SaleService.closeBooking(sale)
    return ok(response, await this.detail(sale.id), 'sales.closed')
  }

  async cancel({ params, response }: HttpContext) {
    const sale = await this.find(params.id)
    await SaleService.cancel(sale)
    return ok(response, await this.detail(sale.id), 'sales.cancelled')
  }

  async addPayment({ auth, params, request, response }: HttpContext) {
    const sale = await this.find(params.id)
    const data = await request.validateUsing(salePaymentValidator)
    await SaleService.addPayment(sale, data, auth.getUserOrFail().id)
    return ok(response, await this.detail(sale.id), 'sales.payment_added')
  }

  async deletePayment({ params, response }: HttpContext) {
    const sale = await this.find(params.id)
    await SaleService.deletePayment(sale, params.paymentId)
    return ok(response, await this.detail(sale.id), 'sales.payment_removed')
  }

  /** Base list query: not deleted, with the customer's id/name/phone. */
  private listQuery(): SaleQuery {
    return Sale.query()
      .withScopes((scopes) => scopes.notDeleted())
      .preload('customer', (q) => q.select('id', 'name', 'phone'))
  }

  private find(id: string) {
    return Sale.query()
      .where('id', id)
      .withScopes((scopes) => scopes.notDeleted())
      .firstOrFail()
  }

  /** Full sale: customer, items, deliveries and payments (with who added them), creator. */
  private async detail(id: string) {
    return Sale.query()
      .where('id', id)
      .withScopes((scopes) => scopes.notDeleted())
      .preload('customer', (q) => q.select('id', 'name', 'phone', 'address'))
      .preload('items', (q) => q.orderBy('id', 'asc'))
      .preload('payments', (q) =>
        q
          // Newest payment first (2026-11-16)
          .orderBy('payment_date', 'desc')
          .orderBy('id', 'desc')
          .preload('creator', (u) => u.select('id', 'name'))
      )
      .preload('deliveries', (q) =>
        q
          // Newest delivery first
          .orderBy('delivered_date', 'desc')
          .orderBy('id', 'desc')
          .preload('items', (i) => i.orderBy('id', 'asc'))
          .preload('creator', (u) => u.select('id', 'name'))
      )
      .preload('creator', (q) => q.select('id', 'name'))
      .firstOrFail()
  }
}
