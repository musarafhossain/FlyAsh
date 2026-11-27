import { PurchaseItemSchema } from '#database/schema'
import { compose } from '@adonisjs/core/helpers'
import { withUuid } from '#models/mixins/with_uuid'
import { belongsTo } from '@adonisjs/lucid/orm'
import type { BelongsTo } from '@adonisjs/lucid/types/relations'
import Purchase from '#models/purchase'
import RawMaterial from '#models/raw_material'

export default class PurchaseItem extends compose(PurchaseItemSchema, withUuid) {
  @belongsTo(() => Purchase)
  declare purchase: BelongsTo<typeof Purchase>

  @belongsTo(() => RawMaterial)
  declare rawMaterial: BelongsTo<typeof RawMaterial>
}
