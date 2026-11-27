import vine from '@vinejs/vine'
import { supplierFields } from '#validators/supplier'
import {
  dateRule,
  idRule,
  moneyRule,
  paginationRules,
  pastDateRule,
  paymentMethodRule,
  positiveMoneyRule,
} from '#validators/rules'

const item = vine.object({
  raw_material_id: idRule().exists({ table: 'raw_materials', column: 'id' }),
  quantity: vine.number().min(0.01).max(9999999999.99).decimal([0, 2]),
  /** Optional: defaults to the raw material's default price */
  unit_price: moneyRule().optional(),
})

const purchaseFields = {
  /** Existing supplier, OR new_supplier to create one inline */
  supplier_id: idRule().exists({ table: 'suppliers', column: 'id' }).optional(),
  new_supplier: vine.object(supplierFields).optional(),
  /** Defaults to today */
  purchase_date: pastDateRule().optional(),
  items: vine.array(item).minLength(1).maxLength(50),
  transport_charge: moneyRule().optional(),
  discount: moneyRule().optional(),
  /** Percent of (subtotal + transport − discount), 0–100 */
  tax_percent: vine.number().min(0).max(100).decimal([0, 2]).optional(),
  notes: vine.string().trim().maxLength(1000).nullable().optional(),
}

export const createPurchaseValidator = vine.create({
  ...purchaseFields,
  /** Money paid to the supplier now */
  payment: vine
    .object({
      amount: positiveMoneyRule(),
      method: paymentMethodRule().optional(),
      note: vine.string().trim().maxLength(500).nullable().optional(),
    })
    .optional(),
})

export const updatePurchaseValidator = vine.create(purchaseFields)

export const listPurchasesValidator = vine.create({
  ...paginationRules,
  supplier_id: idRule().optional(),
  payment_status: vine.enum(['paid', 'partial', 'due', 'unpaid'] as const).optional(),
  from: dateRule().optional(),
  to: dateRule().optional(),
})

export const purchasePaymentValidator = vine.create({
  amount: positiveMoneyRule(),
  /** Defaults to today */
  payment_date: pastDateRule().optional(),
  method: paymentMethodRule().optional(),
  note: vine.string().trim().maxLength(500).nullable().optional(),
})

export const paginationValidator = vine.create(paginationRules)
