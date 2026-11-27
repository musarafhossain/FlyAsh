import vine from '@vinejs/vine'
import { moneyRule, paginationRules } from '#validators/rules'

export const listRawMaterialsValidator = vine.create({
  ...paginationRules,
  active: vine.boolean().optional(),
})

export const rawMaterialValidator = vine.create({
  name: vine
    .string()
    .trim()
    .minLength(1)
    .maxLength(100)
    .unique({
      table: 'raw_materials',
      column: 'name',
      filter: (query, _value, field) => {
        if (field.meta?.rawMaterialId) query.whereNot('id', field.meta.rawMaterialId)
      },
    }),
  default_price: moneyRule(),
})

export const rawMaterialStatusValidator = vine.create({
  is_active: vine.boolean(),
})
