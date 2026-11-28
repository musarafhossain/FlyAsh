import type { HttpContext } from '@adonisjs/core/http'
import Supplier from '#models/supplier'
import Purchase from '#models/purchase'
import AppError from '#exceptions/app_error'
import { created, ok, paginated } from '#helpers/api_response'
import { DEFAULT_LIMIT } from '#validators/rules'
import {
  listSuppliersValidator,
  supplierStatusValidator,
  supplierValidator,
} from '#validators/supplier'

// What the factory still owes the supplier; deleted purchases do not count.
const DUE_SQL = `(SELECT COALESCE(SUM(p.due_amount), 0) FROM purchases p
  WHERE p.supplier_id = suppliers.id AND p.deleted_at IS NULL)`

export default class SuppliersController {
  async index({ request, response }: HttpContext) {
    const {
      page = 1,
      limit = DEFAULT_LIMIT,
      search,
      has_due: hasDue,
      active,
    } = await request.validateUsing(listSuppliersValidator)

    const query = Supplier.query()
      .if(search, (q) => {
        q.where((sub) =>
          sub.where('name', 'like', `%${search}%`).orWhere('phone', 'like', `%${search}%`)
        )
      })
      .if(active !== undefined, (q) => q.where('is_active', active!))
      .if(hasDue, (q) => q.whereRaw(`${DUE_SQL} > 0`))

    Supplier.withTotals(query)

    if (hasDue) {
      query.orderByRaw(`${DUE_SQL} DESC`)
    } else {
      query.orderBy('suppliers.created_at', 'desc')
    }
    query.orderBy('suppliers.id', 'desc')

    const suppliers = await query.paginate(page, limit)
    return paginated(response, suppliers, 'suppliers.list', {
      map: (supplier) => supplier.toResponse(),
    })
  }

  async store({ auth, request, response }: HttpContext) {
    const data = await request.validateUsing(supplierValidator)
    await Supplier.assertPhoneFree(data.phone)

    const supplier = await Supplier.create({
      name: data.name,
      phone: data.phone ?? null,
      address: data.address ?? null,
      notes: data.notes ?? null,
      isActive: true,
      createdBy: auth.getUserOrFail().id,
    })

    return created(response, await this.find(supplier.id), 'suppliers.created')
  }

  async show({ params, response }: HttpContext) {
    return ok(response, await this.find(params.id), 'suppliers.fetched')
  }

  async update({ params, request, response }: HttpContext) {
    const supplier = await Supplier.findOrFail(params.id)
    const data = await request.validateUsing(supplierValidator)
    await Supplier.assertPhoneFree(data.phone, supplier.id)

    supplier.merge({
      name: data.name,
      phone: data.phone ?? null,
      address: data.address ?? null,
      notes: data.notes ?? null,
    })
    await supplier.save()

    return ok(response, await this.find(supplier.id), 'suppliers.updated')
  }

  async status({ params, request, response }: HttpContext) {
    const supplier = await Supplier.findOrFail(params.id)
    const { is_active: isActive } = await request.validateUsing(supplierStatusValidator)
    supplier.isActive = isActive
    await supplier.save()
    return ok(
      response,
      await this.find(supplier.id),
      isActive ? 'suppliers.activated' : 'suppliers.deactivated'
    )
  }

  /**
   * Only suppliers without any purchase (deleted ones included) can be deleted.
   */
  async destroy({ params, response }: HttpContext) {
    const supplier = await Supplier.findOrFail(params.id)
    if (await Purchase.findBy('supplier_id', supplier.id)) {
      throw new AppError('suppliers.has_purchases', 409)
    }
    await supplier.delete()
    return ok(response, null, 'suppliers.deleted')
  }

  private async find(id: string) {
    const query = Supplier.query().where('suppliers.id', id)
    Supplier.withTotals(query)
    const supplier = await query.firstOrFail()
    return supplier.toResponse()
  }
}
