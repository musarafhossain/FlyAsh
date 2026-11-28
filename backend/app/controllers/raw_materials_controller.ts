import type { HttpContext } from '@adonisjs/core/http'
import RawMaterial from '#models/raw_material'
import PurchaseItem from '#models/purchase_item'
import AppError from '#exceptions/app_error'
import { created, ok, paginated } from '#helpers/api_response'
import { money } from '#helpers/money'
import { DEFAULT_LIMIT } from '#validators/rules'
import {
  listRawMaterialsValidator,
  rawMaterialStatusValidator,
  rawMaterialValidator,
} from '#validators/raw_material'

export default class RawMaterialsController {
  async index({ request, response }: HttpContext) {
    const {
      page = 1,
      limit = DEFAULT_LIMIT,
      search,
      active,
    } = await request.validateUsing(listRawMaterialsValidator)

    const materials = await RawMaterial.query()
      .if(search, (q) => q.where('name', 'like', `%${search}%`))
      .if(active !== undefined, (q) => q.where('is_active', active!))
      .orderBy('created_at', 'desc')
      .orderBy('id', 'desc')
      .paginate(page, limit)

    return paginated(response, materials, 'raw_materials.list')
  }

  async store({ request, response }: HttpContext) {
    const data = await request.validateUsing(rawMaterialValidator)
    const material = await RawMaterial.create({
      name: data.name,
      defaultPrice: money(data.default_price),
      isActive: true,
    })
    return created(response, material, 'raw_materials.created')
  }

  async show({ params, response }: HttpContext) {
    return ok(response, await RawMaterial.findOrFail(params.id), 'raw_materials.fetched')
  }

  /** Renaming does not change past purchase lines (they keep a name snapshot). */
  async update({ params, request, response }: HttpContext) {
    const material = await RawMaterial.findOrFail(params.id)
    const data = await request.validateUsing(rawMaterialValidator, {
      meta: { rawMaterialId: material.id },
    })
    material.merge({ name: data.name, defaultPrice: money(data.default_price) })
    await material.save()
    return ok(response, material, 'raw_materials.updated')
  }

  async status({ params, request, response }: HttpContext) {
    const material = await RawMaterial.findOrFail(params.id)
    const { is_active: isActive } = await request.validateUsing(rawMaterialStatusValidator)
    material.isActive = isActive
    await material.save()
    return ok(
      response,
      material,
      isActive ? 'raw_materials.activated' : 'raw_materials.deactivated'
    )
  }

  /** Only raw materials never used on a purchase can be deleted. */
  async destroy({ params, response }: HttpContext) {
    const material = await RawMaterial.findOrFail(params.id)
    if (await PurchaseItem.findBy('raw_material_id', material.id)) {
      throw new AppError('raw_materials.used_in_purchases', 409)
    }
    await material.delete()
    return ok(response, null, 'raw_materials.deleted')
  }
}
