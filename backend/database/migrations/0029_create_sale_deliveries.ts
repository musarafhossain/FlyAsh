import { BaseSchema } from '@adonisjs/lucid/schema'
import { v7 as uuidv7 } from 'uuid'

/**
 * Partial deliveries for booking sales. A booking is delivered in one or
 * more deliveries (date, quantities, note); it becomes "delivered" when
 * every item is fully delivered. `amount` is the delivery's share of the
 * sale total (with tax), used by the reports.
 *
 * Old data: instant sales are fully delivered; each delivered booking gets
 * one delivery for everything, on its delivered date.
 */
export default class extends BaseSchema {
  async up() {
    this.schema.createTable('sale_deliveries', (table) => {
      table.uuid('id').primary()
      table.uuid('sale_id').notNullable().references('id').inTable('sales').onDelete('CASCADE')
      table.date('delivered_date').notNullable()
      table.decimal('amount', 12, 2).notNullable().defaultTo(0)
      table.string('note', 500).nullable()
      table.uuid('created_by').nullable().references('id').inTable('users')
      table.dateTime('created_at').notNullable()
      table.dateTime('updated_at').notNullable()
      table.index(['sale_id', 'delivered_date'])
      table.index(['delivered_date'])
    })

    this.schema.createTable('sale_delivery_items', (table) => {
      table.uuid('id').primary()
      table
        .uuid('sale_delivery_id')
        .notNullable()
        .references('id')
        .inTable('sale_deliveries')
        .onDelete('CASCADE')
      table
        .uuid('sale_item_id')
        .notNullable()
        .references('id')
        .inTable('sale_items')
        .onDelete('CASCADE')
      table.decimal('quantity', 12, 2).notNullable()
      table.decimal('line_total', 12, 2).notNullable()
      table.dateTime('created_at').notNullable()
      table.dateTime('updated_at').notNullable()
    })

    this.schema.alterTable('sale_items', (table) => {
      table.decimal('delivered_quantity', 12, 2).notNullable().defaultTo(0).after('quantity')
    })

    this.defer(async (db) => {
      // Instant sales are delivered when they are made.
      await db
        .from('sale_items')
        .whereIn('sale_id', db.from('sales').where('type', 'instant').select('id'))
        .update({ delivered_quantity: db.raw('quantity') })

      const bookings = await db
        .from('sales')
        .where('type', 'booking')
        .where('status', 'delivered')
        .select('id', 'total', 'sale_date', 'delivered_date', 'created_by')

      const now = new Date()
      for (const sale of bookings) {
        const deliveryId = uuidv7()
        await db.table('sale_deliveries').insert({
          id: deliveryId,
          sale_id: sale.id,
          delivered_date: sale.delivered_date ?? sale.sale_date,
          amount: sale.total,
          note: null,
          created_by: sale.created_by,
          created_at: now,
          updated_at: now,
        })

        const items = await db.from('sale_items').where('sale_id', sale.id)
        for (const item of items) {
          await db.table('sale_delivery_items').insert({
            id: uuidv7(),
            sale_delivery_id: deliveryId,
            sale_item_id: item.id,
            quantity: item.quantity,
            line_total: item.line_total,
            created_at: now,
            updated_at: now,
          })
        }
        await db
          .from('sale_items')
          .where('sale_id', sale.id)
          .update({ delivered_quantity: db.raw('quantity') })
      }
    })
  }

  async down() {
    this.schema.alterTable('sale_items', (table) => {
      table.dropColumn('delivered_quantity')
    })
    this.schema.dropTable('sale_delivery_items')
    this.schema.dropTable('sale_deliveries')
  }
}
