import { SaleDeliveryItemSchema } from '#database/schema'
import { compose } from '@adonisjs/core/helpers'
import { withUuid } from '#models/mixins/with_uuid'
import { belongsTo } from '@adonisjs/lucid/orm'
import type { BelongsTo } from '@adonisjs/lucid/types/relations'
import SaleDelivery from '#models/sale_delivery'
import SaleItem from '#models/sale_item'

/** How much of one sale item a delivery carried. */
export default class SaleDeliveryItem extends compose(SaleDeliveryItemSchema, withUuid) {
  @belongsTo(() => SaleDelivery)
  declare delivery: BelongsTo<typeof SaleDelivery>

  @belongsTo(() => SaleItem)
  declare saleItem: BelongsTo<typeof SaleItem>
}
