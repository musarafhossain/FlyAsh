import type { HttpContext } from '@adonisjs/core/http'
import type { ModelQueryBuilderContract } from '@adonisjs/lucid/types/model'
import Purchase from '#models/purchase'
import Supplier from '#models/supplier'
import PurchaseService from '#services/purchase_service'
import { created, ok, paginated } from '#helpers/api_response'
import { money } from '#helpers/money'
import { DEFAULT_LIMIT } from '#validators/rules'
import {
  createPurchaseValidator,
  listPurchasesValidator,
  paginationValidator,
  purchasePaymentValidator,
  updatePurchaseValidator,
} from '#validators/purchase'

type PurchaseQuery = ModelQueryBuilderContract<typeof Purchase>

type ListFilters = {
  search?: string
  supplier_id?: string
  payment_status?: 'paid' | 'partial' | 'due' | 'unpaid'
  from?: string
  to?: string
}

export default class PurchasesController {
  /**
   * GET /purchases?page&limit&search&supplier_id&payment_status&from&to
   * `summary` adds up total, paid and due over every matching purchase, not only the page.
   */
  async index({ request, response }: HttpContext) {
    const {
      page = 1,
      limit = DEFAULT_LIMIT,
      ...filters
    } = await request.validateUsing(listPurchasesValidator)

    const purchases = await this.applyFilters(this.listQuery(), filters)
      .orderBy('purchases.purchase_date', 'desc')
      .orderBy('purchases.id', 'desc')
      .paginate(page, limit)

    const sums = await this.applyFilters(
      Purchase.query().withScopes((scopes) => scopes.notDeleted()),
      filters
    )
      .sum('purchases.total as total')
      .sum('purchases.paid_amount as paid')
      .sum('purchases.due_amount as due')
      .pojo<{ total: string | null; paid: string | null; due: string | null }>()
      .first()

    return paginated(response, purchases, 'purchases.list', {
      extra: {
        summary: {
          total: money(sums?.total ?? 0),
          paid: money(sums?.paid ?? 0),
          due: money(sums?.due ?? 0),
        },
      },
    })
  }

  /** GET /suppliers/:id/purchases */
  async bySupplier({ params, request, response }: HttpContext) {
    const supplier = await Supplier.findOrFail(params.id)
    const { page = 1, limit = DEFAULT_LIMIT } = await request.validateUsing(paginationValidator)
    const purchases = await this.listQuery()
      .where('purchases.supplier_id', supplier.id)
      .orderBy('purchases.purchase_date', 'desc')
      .orderBy('purchases.id', 'desc')
      .paginate(page, limit)
    return paginated(response, purchases, 'suppliers.purchases_list')
  }

  async store({ auth, request, response }: HttpContext) {
    const data = await request.validateUsing(createPurchaseValidator)
    const id = await PurchaseService.create(data, auth.getUserOrFail().id)
    return created(response, await this.detail(id), 'purchases.saved')
  }

  async show({ params, response }: HttpContext) {
    return ok(response, await this.detail(params.id), 'purchases.fetched')
  }

  async update({ auth, params, request, response }: HttpContext) {
    const purchase = await this.find(params.id)
    const data = await request.validateUsing(updatePurchaseValidator)
    await PurchaseService.update(purchase, data, auth.getUserOrFail().id)
    return ok(response, await this.detail(purchase.id), 'purchases.updated')
  }

  async destroy({ params, response }: HttpContext) {
    const purchase = await this.find(params.id)
    await PurchaseService.softDelete(purchase)
    return ok(response, null, 'purchases.deleted')
  }

  async addPayment({ auth, params, request, response }: HttpContext) {
    const purchase = await this.find(params.id)
    const data = await request.validateUsing(purchasePaymentValidator)
    await PurchaseService.addPayment(purchase, data, auth.getUserOrFail().id)
    return ok(response, await this.detail(purchase.id), 'purchases.payment_added')
  }

  async deletePayment({ params, response }: HttpContext) {
    const purchase = await this.find(params.id)
    await PurchaseService.deletePayment(purchase, params.paymentId)
    return ok(response, await this.detail(purchase.id), 'purchases.payment_removed')
  }

  private applyFilters(query: PurchaseQuery, f: ListFilters): PurchaseQuery {
    return query
      .if(f.supplier_id, (q) => q.where('purchases.supplier_id', f.supplier_id!))
      .if(f.payment_status, (q) =>
        // unpaid = partial or due (Dashboard → Supplier due)
        f.payment_status === 'unpaid'
          ? q.whereIn('purchases.payment_status', ['partial', 'due'])
          : q.where('purchases.payment_status', f.payment_status!)
      )
      .if(f.from, (q) => q.where('purchases.purchase_date', '>=', f.from!))
      .if(f.to, (q) => q.where('purchases.purchase_date', '<=', f.to!))
      .if(f.search, (q) => {
        q.where((sub) => {
          sub
            .where('purchases.purchase_no', 'like', `%${f.search}%`)
            .orWhereHas('supplier', (s) => {
              s.where('name', 'like', `%${f.search}%`).orWhere('phone', 'like', `%${f.search}%`)
            })
        })
      })
  }

  /** Base list query: not deleted, with the supplier's id/name/phone. */
  private listQuery(): PurchaseQuery {
    return Purchase.query()
      .withScopes((scopes) => scopes.notDeleted())
      .preload('supplier', (q) => q.select('id', 'name', 'phone'))
  }

  private find(id: string) {
    return Purchase.query()
      .where('id', id)
      .withScopes((scopes) => scopes.notDeleted())
      .firstOrFail()
  }

  /** Full purchase: supplier, items, payments (with who added them), creator. */
  private async detail(id: string) {
    return Purchase.query()
      .where('id', id)
      .withScopes((scopes) => scopes.notDeleted())
      .preload('supplier', (q) => q.select('id', 'name', 'phone', 'address'))
      .preload('items', (q) => q.orderBy('id', 'asc'))
      .preload('payments', (q) =>
        q
          .orderBy('payment_date', 'desc')
          .orderBy('id', 'desc')
          .preload('creator', (u) => u.select('id', 'name'))
      )
      .preload('creator', (q) => q.select('id', 'name'))
      .firstOrFail()
  }
}
