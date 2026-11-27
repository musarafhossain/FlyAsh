import { BaseSchema } from '@adonisjs/lucid/schema'

/** Labour management now records attendance only; wages are external. */
export default class extends BaseSchema {
  async up() {
    this.schema.dropTable('wage_payments')
    this.schema.alterTable('attendances', (table) => {
      table.dropColumn('wage_type')
      table.dropColumn('wage_amount')
    })
    this.schema.alterTable('labours', (table) => {
      table.dropColumn('wage_type')
      table.dropColumn('wage_amount')
    })
  }

  async down() {
    this.schema.alterTable('labours', (table) => {
      table.enum('wage_type', ['daily', 'monthly']).notNullable().defaultTo('daily')
      table.decimal('wage_amount', 12, 2).notNullable().defaultTo(0)
    })
    this.schema.alterTable('attendances', (table) => {
      table.enum('wage_type', ['daily', 'monthly']).notNullable().defaultTo('daily')
      table.decimal('wage_amount', 12, 2).notNullable().defaultTo(0)
    })
    this.schema.createTable('wage_payments', (table) => {
      table.uuid('id').primary()
      table.uuid('labour_id').notNullable().references('id').inTable('labours')
      table.string('wage_month', 7).notNullable()
      table.decimal('amount', 12, 2).notNullable()
      table.date('payment_date').notNullable()
      table.string('method', 20).notNullable().defaultTo('cash')
      table.string('note', 500).nullable()
      table.uuid('created_by').notNullable().references('id').inTable('users')
      table.timestamps(true, true)
      // 0028 adds this index; restore it so 0028's down can drop it again
      table.index(['payment_date'])
    })
  }
}
