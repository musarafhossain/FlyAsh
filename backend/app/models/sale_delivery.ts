import { SaleDeliverySchema } from '#database/schema'
import { compose } from '@adonisjs/core/helpers'
import { withUuid } from '#models/mixins/with_uuid'
import { belongsTo, hasMany } from '@adonisjs/lucid/orm'
import type { BelongsTo, HasMany } from '@adonisjs/lucid/types/relations'
import Sale from '#models/sale'
import SaleDeliveryItem from '#models/sale_delivery_item'
import User from '#models/user'

/** One delivery of a booking: a date, the quantities and a note. */
export default class SaleDelivery extends compose(SaleDeliverySchema, withUuid) {
  @belongsTo(() => Sale)
  declare sale: BelongsTo<typeof Sale>

  @hasMany(() => SaleDeliveryItem)
  declare items: HasMany<typeof SaleDeliveryItem>

  @belongsTo(() => User, { foreignKey: 'createdBy', serializeAs: 'created_by' })
  declare creator: BelongsTo<typeof User>
}
