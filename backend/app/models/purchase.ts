import { PurchaseSchema } from '#database/schema'
import { compose } from '@adonisjs/core/helpers'
import { withUuid } from '#models/mixins/with_uuid'
import { belongsTo, hasMany, scope } from '@adonisjs/lucid/orm'
import type { BelongsTo, HasMany } from '@adonisjs/lucid/types/relations'
import Supplier from '#models/supplier'
import PurchaseItem from '#models/purchase_item'
import PurchasePayment from '#models/purchase_payment'
import User from '#models/user'

export default class Purchase extends compose(PurchaseSchema, withUuid) {
  @belongsTo(() => Supplier)
  declare supplier: BelongsTo<typeof Supplier>

  @hasMany(() => PurchaseItem)
  declare items: HasMany<typeof PurchaseItem>

  @hasMany(() => PurchasePayment)
  declare payments: HasMany<typeof PurchasePayment>

  @belongsTo(() => User, { foreignKey: 'createdBy', serializeAs: 'created_by' })
  declare creator: BelongsTo<typeof User>

  /** Excludes soft-deleted purchases. Use on every query. */
  static notDeleted = scope((query) => {
    query.whereNull('purchases.deleted_at')
  })
}
