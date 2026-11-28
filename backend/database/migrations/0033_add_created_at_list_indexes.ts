import { BaseSchema } from '@adonisjs/lucid/schema'

/**
 * Every list now shows the newest record first (created_at desc, id desc).
 * These indexes match that sort for the lists that sorted by another column before.
 */
const INDEXES: [table: string, columns: string[]][] = [
  // Sales list: not deleted, newest first
  ['sales', ['deleted_at', 'created_at']],
  // Purchases list: not deleted, newest first
  ['purchases', ['deleted_at', 'created_at']],
  ['expenses', ['created_at']],
  ['suppliers', ['created_at']],
  ['raw_materials', ['created_at']],
]

export default class extends BaseSchema {
  async up() {
    for (const [table, columns] of INDEXES) {
      this.schema.alterTable(table, (t) => {
        t.index(columns)
      })
    }
  }

  async down() {
    for (const [table, columns] of INDEXES) {
      this.schema.alterTable(table, (t) => {
        t.dropIndex(columns)
      })
    }
  }
}
