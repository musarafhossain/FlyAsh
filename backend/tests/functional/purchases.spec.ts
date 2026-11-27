import { test } from '@japa/runner'
import testUtils from '@adonisjs/core/services/test_utils'
import RawMaterial from '#models/raw_material'
import Supplier from '#models/supplier'
import { API, createUser } from '#tests/helpers'

async function setup() {
  const user = await createUser()
  const material = await RawMaterial.create({
    name: 'Test Ash',
    defaultPrice: '900.00',
    isActive: true,
  })
  const supplier = await Supplier.create({
    name: 'Test Supplier',
    phone: '9733333333',
    isActive: true,
  })
  return { user, material, supplier }
}

test.group('Suppliers', (group) => {
  group.each.setup(() => testUtils.db().withGlobalTransaction())

  test('create, update, list and delete a supplier', async ({ client, assert }) => {
    const user = await createUser()
    const created = await client
      .post(`${API}/suppliers`)
      .loginAs(user)
      .json({ name: 'Ash Traders', phone: '9744444444', address: 'Bardhaman' })
    created.assertStatus(201)
    const id = created.body().data.id
    assert.containsSubset(created.body().data, {
      name: 'Ash Traders',
      total_due: '0.00',
      purchases_count: 0,
    })

    const dup = await client
      .post(`${API}/suppliers`)
      .loginAs(user)
      .json({ name: 'Other', phone: '9744444444' })
    dup.assertStatus(422)

    const updated = await client
      .put(`${API}/suppliers/${id}`)
      .loginAs(user)
      .json({ name: 'Ash Traders Ltd', phone: '9744444444' })
    updated.assertStatus(200)
    assert.equal(updated.body().data.name, 'Ash Traders Ltd')

    const status = await client
      .patch(`${API}/suppliers/${id}/status`)
      .loginAs(user)
      .json({ is_active: false })
    assert.isFalse(status.body().data.is_active)

    const list = await client.get(`${API}/suppliers?search=Ash Traders`).loginAs(user)
    assert.isTrue(list.body().data.items.some((s: any) => s.id === id))

    const removed = await client.delete(`${API}/suppliers/${id}`).loginAs(user)
    removed.assertStatus(200)
  })

  test('a supplier with purchases cannot be deleted', async ({ client }) => {
    const { user, material, supplier } = await setup()
    await client
      .post(`${API}/purchases`)
      .loginAs(user)
      .json({ supplier_id: supplier.id, items: [{ raw_material_id: material.id, quantity: 1 }] })
    const response = await client.delete(`${API}/suppliers/${supplier.id}`).loginAs(user)
    response.assertStatus(409)
  })
})

test.group('Raw materials', (group) => {
  group.each.setup(() => testUtils.db().withGlobalTransaction())

  test('create, update and delete a raw material', async ({ client, assert }) => {
    const user = await createUser()
    const created = await client
      .post(`${API}/raw-materials`)
      .loginAs(user)
      .json({ name: 'River Sand', default_price: 1500 })
    created.assertStatus(201)
    const id = created.body().data.id
    assert.equal(created.body().data.default_price, '1500.00')
    assert.notProperty(created.body().data, 'unit')

    const dup = await client
      .post(`${API}/raw-materials`)
      .loginAs(user)
      .json({ name: 'River Sand', default_price: 10 })
    dup.assertStatus(422)

    const updated = await client
      .put(`${API}/raw-materials/${id}`)
      .loginAs(user)
      .json({ name: 'River Sand', default_price: 1600 })
    assert.equal(updated.body().data.default_price, '1600.00')

    const removed = await client.delete(`${API}/raw-materials/${id}`).loginAs(user)
    removed.assertStatus(200)
  })

  test('a raw material used on a purchase cannot be deleted', async ({ client }) => {
    const { user, material, supplier } = await setup()
    await client
      .post(`${API}/purchases`)
      .loginAs(user)
      .json({ supplier_id: supplier.id, items: [{ raw_material_id: material.id, quantity: 1 }] })
    const response = await client.delete(`${API}/raw-materials/${material.id}`).loginAs(user)
    response.assertStatus(409)
  })

  test('the migration seeds the default raw materials', async ({ client, assert }) => {
    const user = await createUser()
    const list = await client.get(`${API}/raw-materials?limit=100`).loginAs(user)
    const names = list.body().data.items.map((m: any) => m.name)
    assert.includeMembers(names, ['Fly Ash', 'Cement', 'Stone Dust'])
  })
})

test.group('Purchases', (group) => {
  group.each.setup(() => testUtils.db().withGlobalTransaction())

  test('totals, number and partial payment on create', async ({ client, assert }) => {
    const { user, material, supplier } = await setup()
    const response = await client
      .post(`${API}/purchases`)
      .loginAs(user)
      .json({
        supplier_id: supplier.id,
        purchase_date: '2026-10-05',
        // 10 × 900 (default price) + 5 × 1000
        items: [
          { raw_material_id: material.id, quantity: 10 },
          { raw_material_id: material.id, quantity: 5, unit_price: 1000 },
        ],
        transport_charge: 500,
        discount: 500,
        tax_percent: 5,
        payment: { amount: 5000, method: 'upi' },
      })
    response.assertStatus(201)
    const data = response.body().data
    // subtotal 14000; taxable 14000; tax 700; total 14700
    assert.containsSubset(data, {
      subtotal: '14000.00',
      tax_amount: '700.00',
      total: '14700.00',
      paid_amount: '5000.00',
      due_amount: '9700.00',
      payment_status: 'partial',
      purchase_date: '2026-10-05',
    })
    assert.match(data.purchase_no, /^PUR-\d{6}$/)
    assert.lengthOf(data.items, 2)
    assert.containsSubset(data.items[0], {
      raw_material_name: 'Test Ash',
      unit_price: '900.00',
      line_total: '9000.00',
    })
    assert.notProperty(data.items[0], 'unit')
    assert.containsSubset(data.payments[0], { amount: '5000.00', method: 'upi' })
  })

  test('purchase numbers go up one by one', async ({ client, assert }) => {
    const { user, material, supplier } = await setup()
    const body = {
      supplier_id: supplier.id,
      items: [{ raw_material_id: material.id, quantity: 1 }],
    }
    const a = await client.post(`${API}/purchases`).loginAs(user).json(body)
    const b = await client.post(`${API}/purchases`).loginAs(user).json(body)
    const num = (r: any) => Number(r.body().data.purchase_no.replace(/\D/g, ''))
    assert.equal(num(b), num(a) + 1)
  })

  test('creates a new supplier inline and needs a supplier', async ({ client, assert }) => {
    const { user, material } = await setup()
    const response = await client
      .post(`${API}/purchases`)
      .loginAs(user)
      .json({
        new_supplier: { name: 'Inline Supplier', phone: '9755555555' },
        items: [{ raw_material_id: material.id, quantity: 2 }],
      })
    response.assertStatus(201)
    assert.equal(response.body().data.supplier.name, 'Inline Supplier')
    assert.equal(response.body().data.payment_status, 'due')

    const none = await client
      .post(`${API}/purchases`)
      .loginAs(user)
      .json({ items: [{ raw_material_id: material.id, quantity: 2 }] })
    none.assertStatus(422)
  })

  test('later payments, limits and removing a payment', async ({ client, assert }) => {
    const { user, material, supplier } = await setup()
    const created = await client
      .post(`${API}/purchases`)
      .loginAs(user)
      .json({
        supplier_id: supplier.id,
        purchase_date: '2026-10-05',
        items: [{ raw_material_id: material.id, quantity: 10 }],
      })
    const id = created.body().data.id

    const over = await client
      .post(`${API}/purchases/${id}/payments`)
      .loginAs(user)
      .json({ amount: 9001 })
    over.assertStatus(400)

    const early = await client
      .post(`${API}/purchases/${id}/payments`)
      .loginAs(user)
      .json({ amount: 100, payment_date: '2026-10-01' })
    early.assertStatus(400)

    const first = await client
      .post(`${API}/purchases/${id}/payments`)
      .loginAs(user)
      .json({ amount: 4000, payment_date: '2026-10-10', method: 'bank' })
    first.assertStatus(200)
    assert.containsSubset(first.body().data, {
      paid_amount: '4000.00',
      due_amount: '5000.00',
      payment_status: 'partial',
    })

    const full = await client
      .post(`${API}/purchases/${id}/payments`)
      .loginAs(user)
      .json({ amount: 5000, payment_date: '2026-10-12' })
    assert.equal(full.body().data.payment_status, 'paid')

    const supplierRow = await client.get(`${API}/suppliers/${supplier.id}`).loginAs(user)
    assert.containsSubset(supplierRow.body().data, {
      total_purchases: '9000.00',
      total_paid: '9000.00',
      total_due: '0.00',
      purchases_count: 1,
    })

    const paymentId = full.body().data.payments.find((p: any) => p.amount === '5000.00').id
    const removed = await client
      .delete(`${API}/purchases/${id}/payments/${paymentId}`)
      .loginAs(user)
    assert.containsSubset(removed.body().data, {
      paid_amount: '4000.00',
      due_amount: '5000.00',
      payment_status: 'partial',
    })

    // The date cannot move after the first payment
    const edit = await client
      .put(`${API}/purchases/${id}`)
      .loginAs(user)
      .json({
        supplier_id: supplier.id,
        purchase_date: '2026-10-11',
        items: [{ raw_material_id: material.id, quantity: 10 }],
      })
    edit.assertStatus(422)

    // Lowering the total below what was paid is refused
    const shrink = await client
      .put(`${API}/purchases/${id}`)
      .loginAs(user)
      .json({
        supplier_id: supplier.id,
        purchase_date: '2026-10-05',
        items: [{ raw_material_id: material.id, quantity: 1 }],
      })
    shrink.assertStatus(400)
  })

  test('list filters and summary, and soft delete', async ({ client, assert }) => {
    const { user, material, supplier } = await setup()
    const make = (quantity: number, payment?: number) =>
      client
        .post(`${API}/purchases`)
        .loginAs(user)
        .json({
          supplier_id: supplier.id,
          purchase_date: '2026-10-05',
          items: [{ raw_material_id: material.id, quantity, unit_price: 100 }],
          ...(payment ? { payment: { amount: payment } } : {}),
        })
    const a = await make(10, 1000) // paid
    await make(20, 500) // partial
    await make(30) // due

    const list = await client
      .get(`${API}/purchases?supplier_id=${supplier.id}&from=2026-10-01&to=2026-10-31`)
      .loginAs(user)
    list.assertStatus(200)
    assert.lengthOf(list.body().data.items, 3)
    assert.deepEqual(list.body().data.summary, {
      total: '6000.00',
      paid: '1500.00',
      due: '4500.00',
    })

    const due = await client
      .get(`${API}/purchases?supplier_id=${supplier.id}&payment_status=due`)
      .loginAs(user)
    assert.lengthOf(due.body().data.items, 1)

    // unpaid = partial + due
    const unpaid = await client
      .get(`${API}/purchases?supplier_id=${supplier.id}&payment_status=unpaid`)
      .loginAs(user)
    unpaid.assertStatus(200)
    assert.lengthOf(unpaid.body().data.items, 2)
    assert.equal(unpaid.body().data.summary.due, '4500.00')

    const bySupplier = await client.get(`${API}/suppliers/${supplier.id}/purchases`).loginAs(user)
    assert.lengthOf(bySupplier.body().data.items, 3)

    const removed = await client.delete(`${API}/purchases/${a.body().data.id}`).loginAs(user)
    removed.assertStatus(200)
    const gone = await client.get(`${API}/purchases/${a.body().data.id}`).loginAs(user)
    gone.assertStatus(404)

    const after = await client.get(`${API}/purchases?supplier_id=${supplier.id}`).loginAs(user)
    assert.lengthOf(after.body().data.items, 2)
    assert.equal(after.body().data.summary.total, '5000.00')
  })
})
