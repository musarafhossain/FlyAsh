import vine from '@vinejs/vine'
import { nameRule, paginationRules, phoneRule } from '#validators/rules'

export const listSuppliersValidator = vine.create({
  ...paginationRules,
  has_due: vine.boolean().optional(),
  active: vine.boolean().optional(),
})

/** Phone uniqueness is checked in Supplier.assertPhoneFree. */
export const supplierFields = {
  name: nameRule(),
  /** Optional; unique when given */
  phone: phoneRule().nullable().optional(),
  address: vine.string().trim().maxLength(500).nullable().optional(),
}

export const supplierValidator = vine.create({
  ...supplierFields,
  notes: vine.string().trim().maxLength(1000).nullable().optional(),
})

export const supplierStatusValidator = vine.create({
  is_active: vine.boolean(),
})
