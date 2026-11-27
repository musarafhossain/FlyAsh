import { BaseSchema } from '@adonisjs/lucid/schema'
import { v7 as uuidv7 } from 'uuid'

/**
 * Raw material purchases from suppliers: like sales (number counter, line
 * items, transport / discount / tax, partial and later payments) but with
 * no bookings, deliveries, status or units. Seeds the three usual raw materials.
 */
export default class extends BaseSchema {
  async up() {
    this.schema.createTable('suppliers', (table) => {
      table.uuid('id').primary()
      table.string('name', 150).notNullable()
      table.string('phone', 15).nullable().unique()
      table.string('address', 500).nullable()
      table.text('notes').nullable()
      table.boolean('is_active').notNullable().defaultTo(true).index()
      table.uuid('created_by').nullable().references('id').inTable('users')
      table.dateTime('created_at').notNullable()
      table.dateTime('updated_at').notNullable()
    })

    this.schema.createTable('raw_materials', (table) => {
      table.uuid('id').primary()
      table.string('name', 100).notNullable().unique()
      table.decimal('default_price', 12, 2).notNullable().defaultTo(0)
      table.boolean('is_active').notNullable().defaultTo(true).index()
      table.dateTime('created_at').notNullable()
      table.dateTime('updated_at').notNullable()
    })

    this.schema.createTable('purchases', (table) => {
      table.uuid('id').primary()
      table.string('purchase_no', 20).notNullable().unique()
      table.uuid('supplier_id').notNullable().references('id').inTable('suppliers')
      table.date('purchase_date').notNullable()
      table.decimal('subtotal', 12, 2).notNullable().defaultTo(0)
      table.decimal('transport_charge', 12, 2).notNullable().defaultTo(0)
      table.decimal('discount', 12, 2).notNullable().defaultTo(0)
      table.decimal('tax_percent', 5, 2).notNullable().defaultTo(0)
      table.decimal('tax_amount', 12, 2).notNullable().defaultTo(0)
      table.decimal('total', 12, 2).notNullable().defaultTo(0)
      table.decimal('paid_amount', 12, 2).notNullable().defaultTo(0)
      table.decimal('due_amount', 12, 2).notNullable().defaultTo(0)
      table.string('payment_status', 20).notNullable().defaultTo('due')
      table.text('notes').nullable()
      table.uuid('created_by').nullable().references('id').inTable('users')
      table.dateTime('created_at').notNullable()
      table.dateTime('updated_at').notNullable()
      table.dateTime('deleted_at').nullable().index()
      table.index(['purchase_date'])
      table.index(['supplier_id', 'purchase_date'])
      table.index(['payment_status'])
    })

    this.schema.createTable('purchase_items', (table) => {
      table.uuid('id').primary()
      table
        .uuid('purchase_id')
        .notNullable()
        .references('id')
        .inTable('purchases')
        .onDelete('CASCADE')
      table.uuid('raw_material_id').notNullable().references('id').inTable('raw_materials')
      table.string('raw_material_name', 100).notNullable()
      table.decimal('quantity', 12, 2).notNullable()
      table.decimal('unit_price', 12, 2).notNullable()
      table.decimal('line_total', 12, 2).notNullable()
      table.dateTime('created_at').notNullable()
      table.dateTime('updated_at').notNullable()
    })

    this.schema.createTable('purchase_payments', (table) => {
      table.uuid('id').primary()
      table
        .uuid('purchase_id')
        .notNullable()
        .references('id')
        .inTable('purchases')
        .onDelete('CASCADE')
      table.decimal('amount', 12, 2).notNullable()
      table.date('payment_date').notNullable().index()
      table.string('method', 20).notNullable().defaultTo('cash')
      table.string('note', 255).nullable()
      table.uuid('created_by').nullable().references('id').inTable('users')
      table.dateTime('created_at').notNullable()
      table.dateTime('updated_at').notNullable()
    })

    this.schema.alterTable('factory_settings', (table) => {
      table.string('purchase_prefix', 10).notNullable().defaultTo('PUR-').after('last_invoice_no')
      table
        .integer('last_purchase_no')
        .unsigned()
        .notNullable()
        .defaultTo(0)
        .after('purchase_prefix')
    })

    this.defer(async (db) => {
      const now = new Date()
      const materials = [{ name: 'Fly Ash' }, { name: 'Cement' }, { name: 'Stone Dust' }]
      for (const material of materials) {
        await db.table('raw_materials').insert({
          id: uuidv7(),
          ...material,
          default_price: 0,
          is_active: true,
          created_at: now,
          updated_at: now,
        })
      }
    })
  }

  async down() {
    this.schema.alterTable('factory_settings', (table) => {
      table.dropColumn('last_purchase_no')
      table.dropColumn('purchase_prefix')
    })
    this.schema.dropTable('purchase_payments')
    this.schema.dropTable('purchase_items')
    this.schema.dropTable('purchases')
    this.schema.dropTable('raw_materials')
    this.schema.dropTable('suppliers')
  }
}
