import { BaseSchema } from '@adonisjs/lucid/schema'

/** Actual deliveries live in sale_deliveries / sale_delivery_items. */
export default class extends BaseSchema {
  async up() {
    this.schema.alterTable('sales', (table) => {
      table.dropIndex(['status', 'delivery_date'])
      table.dropColumn('delivery_date')
      table.dropColumn('delivery_address')
    })
  }

  async down() {
    this.schema.alterTable('sales', (table) => {
      table.date('delivery_date').nullable().after('sale_date')
      table.string('delivery_address', 500).nullable().after('delivered_date')
      table.index(['status', 'delivery_date'])
    })
  }
}
