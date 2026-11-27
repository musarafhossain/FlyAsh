import { SupplierSchema } from '#database/schema'
import { compose } from '@adonisjs/core/helpers'
import { withUuid } from '#models/mixins/with_uuid'
import { hasMany } from '@adonisjs/lucid/orm'
import type { HasMany } from '@adonisjs/lucid/types/relations'
import type { ModelQueryBuilderContract } from '@adonisjs/lucid/types/model'
import db from '@adonisjs/lucid/services/db'
import Purchase from '#models/purchase'
import { money } from '#helpers/money'
import AppError from '#exceptions/app_error'

export default class Supplier extends compose(SupplierSchema, withUuid) {
  @hasMany(() => Purchase)
  declare purchases: HasMany<typeof Purchase>

  /**
   * Adds total_purchases / total_paid / total_due and purchases_count as
   * extras. Deleted purchases do not count.
   */
  static withTotals(query: ModelQueryBuilderContract<typeof Supplier>) {
    const sum = (column: string, alias: string) =>
      db.raw(
        `(SELECT COALESCE(SUM(p.${column}), 0) FROM purchases p
          WHERE p.supplier_id = suppliers.id
          AND p.deleted_at IS NULL) AS ${alias}`
      )
    return query
      .select('suppliers.*')
      .select(sum('total', 'total_purchases'))
      .select(sum('paid_amount', 'total_paid'))
      .select(sum('due_amount', 'total_due'))
      .select(
        db.raw(
          `(SELECT COUNT(*) FROM purchases p WHERE p.supplier_id = suppliers.id
            AND p.deleted_at IS NULL) AS purchases_count`
        )
      )
  }

  /** Phone numbers are unique among suppliers. */
  static async assertPhoneFree(
    phone: string | null | undefined,
    exceptId?: string,
    field = 'phone'
  ) {
    if (!phone) return
    const existing = await Supplier.query()
      .where('phone', phone)
      .if(exceptId, (q) => q.whereNot('id', exceptId!))
      .first()
    if (existing) {
      throw AppError.validation(
        field,
        'suppliers.phone_taken',
        { name: existing.name },
        { existing_supplier_id: existing.id }
      )
    }
  }

  /** API shape: model fields + totals (when loaded with withTotals). */
  toResponse() {
    return {
      ...this.serialize(),
      total_purchases: money(this.$extras.total_purchases),
      total_paid: money(this.$extras.total_paid),
      total_due: money(this.$extras.total_due),
      purchases_count: Number(this.$extras.purchases_count ?? 0),
    }
  }
}
