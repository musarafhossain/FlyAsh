import { LabourSchema } from '#database/schema'
import { compose } from '@adonisjs/core/helpers'
import { withUuid } from '#models/mixins/with_uuid'
import { hasMany } from '@adonisjs/lucid/orm'
import type { HasMany } from '@adonisjs/lucid/types/relations'
import type { ModelQueryBuilderContract } from '@adonisjs/lucid/types/model'
import Attendance from '#models/attendance'

export default class Labour extends compose(LabourSchema, withUuid) {
  /** "labour" is treated as uncountable by the pluralizer, so set it explicitly. */
  static table = 'labours'

  @hasMany(() => Attendance)
  declare attendances: HasMany<typeof Attendance>

  /** Labours employed on a date: joined on/before it and not left before it. */
  static activeOn(query: ModelQueryBuilderContract<typeof Labour>, date: string) {
    return query.where('joining_date', '<=', date).where((q) => {
      q.whereNull('left_date').orWhere('left_date', '>=', date)
    })
  }

  /** API shape: model fields plus today's attendance state. */
  toResponse() {
    return {
      ...this.serialize(),
      present_today: Boolean(Number(this.$extras.present_today ?? 0)),
    }
  }
}
