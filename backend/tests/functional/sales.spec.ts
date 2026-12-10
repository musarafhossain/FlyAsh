import { test } from '@japa/runner'
import testUtils from '@adonisjs/core/services/test_utils'
import Product from '#models/product'
import Customer from '#models/customer'
import { API, createUser } from '#tests/helpers'
import { today } from '#helpers/dates'

async function setup() {
  const user = await createUser()
  const brick = await Product.create({
    name: `Brick ${Math.random()}`,
    defaultPrice: '6.50',
    isActive: true,
  })
  const block = await Product.create({
    name: `Block ${Math.random()}`,
    defaultPrice: '45.00',
    isActive: true,
  })
  const customer = await Customer.create({
    name: 'Rahim Traders',
    phone: `97${String(Date.now()).slice(-8)}`,
    isActive: true,
  })
  return { user, brick, block, customer }
}

test.group('Sales: calculations', (group) => {
  group.each.setup(() => testUtils.db().withGlobalTransaction())

  test('instant sale: totals, due, status and snapshots (no cost)', async ({ client, assert }) => {
    const { user, brick, block, customer } = await setup()

    const response = await client
      .post(`${API}/sales`)
      .loginAs(user)
      .json({
        type: 'instant',
        customer_id: customer.id,
        items: [
          { product_id: brick.id, quantity: 5000 },
          { product_id: block.id, quantity: 100, unit_price: '50.00' },
        ],
        transport_charge: 1500,
        discount: 500,
        payment: { amount: 10000, method: 'upi' },
      })

    response.assertStatus(201)
    const sale = response.body().data
    // brick: 5000 × 6.50 = 32500 · block: 100 × 50 = 5000
    assert.containsSubset(sale, {
      type: 'instant',
      status: 'delivered',
      delivered_date: today(),
      subtotal: '37500.00',
      transport_charge: '1500.00',
      discount: '500.00',
      total: '38500.00',
      paid_amount: '10000.00',
      due_amount: '28500.00',
      payment_status: 'partial',
    })
    assert.match(sale.invoice_no, /^INV-\d{6}$/)
    assert.notProperty(sale, 'profit')
    assert.notProperty(sale, 'total_cost')
    assert.notProperty(sale.items[0], 'unit_cost')
    assert.lengthOf(sale.items, 2)
    assert.containsSubset(sale.items[0], {
      product_name: brick.name,
      line_total: '32500.00',
    })
    assert.equal(sale.payments[0].created_by.id, user.id)
    assert.equal(sale.created_by.name, user.name)

    // Product price changes do not affect the old sale
    brick.defaultPrice = '9.00'
    await brick.save()
    const again = await client.get(`${API}/sales/${sale.id}`).loginAs(user)
    assert.equal(again.body().data.total, '38500.00')

    // Customer due
    const cust = await client.get(`${API}/customers/${customer.id}`).loginAs(user)
    assert.containsSubset(cust.body().data, { total_sales: '38500.00', total_due: '28500.00' })
  })

  test('ids are UUID v7; invoice numbers come from the counter, one after another', async ({
    client,
    assert,
  }) => {
    const { user, brick, customer } = await setup()
    const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/
    const body = {
      type: 'instant',
      customer_id: customer.id,
      items: [{ product_id: brick.id, quantity: 10 }],
    }

    const first = (await client.post(`${API}/sales`).loginAs(user).json(body)).body().data
    const second = (await client.post(`${API}/sales`).loginAs(user).json(body)).body().data
    assert.match(first.id, uuid)
    assert.match(first.items[0].id, uuid)
    assert.match(customer.id, uuid)
    assert.isTrue(second.id > first.id, 'UUID v7 sorts by creation time')
    const n = (inv: string) => Number(inv.replace(/\D/g, ''))
    assert.equal(n(second.invoice_no), n(first.invoice_no) + 1)

    // Old numeric ids are not routes any more; a bad id in the body is a 422
    const numeric = await client.get(`${API}/sales/1`).loginAs(user)
    numeric.assertStatus(404)
    const bad = await client
      .post(`${API}/sales`)
      .loginAs(user)
      .json({ ...body, customer_id: 1 })
    bad.assertStatus(422)
  })

  test('tax: a percent of subtotal + transport − discount', async ({ client, assert }) => {
    const { user, brick, customer } = await setup()
    // 1000 × 6.50 = 6500 + 500 transport − 0 discount = 7000
    const res = await client
      .post(`${API}/sales`)
      .loginAs(user)
      .json({
        type: 'instant',
        customer_id: customer.id,
        items: [{ product_id: brick.id, quantity: 1000 }],
        transport_charge: 500,
        tax_percent: 5,
      })
    res.assertStatus(201)
    assert.containsSubset(res.body().data, {
      tax_percent: '5.00',
      tax_amount: '350.00',
      total: '7350.00',
      due_amount: '7350.00',
    })

    const id = res.body().data.id
    const edited = await client
      .put(`${API}/sales/${id}`)
      .loginAs(user)
      .json({
        customer_id: customer.id,
        items: [{ product_id: brick.id, quantity: 1000 }],
        transport_charge: 500,
      })
    assert.containsSubset(edited.body().data, { tax_amount: '0.00', total: '7000.00' })

    const tooMuch = await client
      .post(`${API}/sales`)
      .loginAs(user)
      .json({
        type: 'instant',
        customer_id: customer.id,
        items: [{ product_id: brick.id, quantity: 1 }],
        tax_percent: 120,
      })
    tooMuch.assertStatus(422)
  })

  test('payments: no overpayment, paying the rest makes it paid', async ({ client, assert }) => {
    const { user, brick, customer } = await setup()
    const created = await client
      .post(`${API}/sales`)
      .loginAs(user)
      .json({
        type: 'instant',
        customer_id: customer.id,
        items: [{ product_id: brick.id, quantity: 1000 }],
      })
    const sale = created.body().data
    assert.equal(sale.payment_status, 'due')

    const tooMuch = await client
      .post(`${API}/sales/${sale.id}/payments`)
      .loginAs(user)
      .json({ amount: 7000 })
    tooMuch.assertStatus(400)

    const rest = await client
      .post(`${API}/sales/${sale.id}/payments`)
      .loginAs(user)
      .json({ amount: 6500 })
    rest.assertStatus(200)
    assert.containsSubset(rest.body().data, {
      paid_amount: '6500.00',
      due_amount: '0.00',
      payment_status: 'paid',
    })

    const paymentId = rest.body().data.payments[0].id
    const removed = await client
      .delete(`${API}/sales/${sale.id}/payments/${paymentId}`)
      .loginAs(user)
    assert.equal(removed.body().data.payment_status, 'due')
  })

  test('edit is rejected when the new total is less than paid', async ({ client }) => {
    const { user, brick, customer } = await setup()
    const created = await client
      .post(`${API}/sales`)
      .loginAs(user)
      .json({
        type: 'instant',
        customer_id: customer.id,
        items: [{ product_id: brick.id, quantity: 1000 }],
        payment: { amount: 6000 },
      })
    const id = created.body().data.id

    const edit = await client
      .put(`${API}/sales/${id}`)
      .loginAs(user)
      .json({
        customer_id: customer.id,
        items: [{ product_id: brick.id, quantity: 100 }],
      })
    edit.assertStatus(400)
  })

  test('discount larger than subtotal + transport is rejected', async ({ client }) => {
    const { user, brick, customer } = await setup()
    const response = await client
      .post(`${API}/sales`)
      .loginAs(user)
      .json({
        type: 'instant',
        customer_id: customer.id,
        items: [{ product_id: brick.id, quantity: 10 }],
        discount: 1000,
      })
    response.assertStatus(400)
  })
})

test.group('Sales: bookings', (group) => {
  group.each.setup(() => testUtils.db().withGlobalTransaction())

  test('booking can be created without a delivery date', async ({ client }) => {
    const { user, brick, customer } = await setup()
    const response = await client
      .post(`${API}/sales`)
      .loginAs(user)
      .json({
        type: 'booking',
        customer_id: customer.id,
        items: [{ product_id: brick.id, quantity: 10 }],
      })
    response.assertStatus(201)
  })

  test('booked is not in delivered dues; delivered → counts in dues', async ({
    client,
    assert,
  }) => {
    const { user, brick, customer } = await setup()
    const created = await client
      .post(`${API}/sales`)
      .loginAs(user)
      .json({
        type: 'booking',
        customer_id: customer.id,
        items: [{ product_id: brick.id, quantity: 1000 }],
        payment: { amount: 2000, note: 'Advance' },
      })
    created.assertStatus(201)
    const sale = created.body().data
    assert.containsSubset(sale, { status: 'booked', delivered_date: null, due_amount: '4500.00' })

    // An open booking's due counts for the customer (owed on delivery)
    let cust = await client.get(`${API}/customers/${customer.id}`).loginAs(user)
    assert.containsSubset(cust.body().data, {
      total_due: '4500.00',
      booking_due: '4500.00',
      sales_count: 1,
    })

    const cancel = await client.post(`${API}/sales/${sale.id}/cancel`).loginAs(user)
    cancel.assertStatus(400) // has payments

    const deliver = await client.post(`${API}/sales/${sale.id}/deliver`).loginAs(user).json({})
    assert.containsSubset(deliver.body().data, { status: 'delivered', delivered_date: today() })

    // Delivered: still owed, but no longer a booking due
    cust = await client.get(`${API}/customers/${customer.id}`).loginAs(user)
    assert.containsSubset(cust.body().data, { total_due: '4500.00', booking_due: '0.00' })
    const listed = await client.get(`${API}/customers?has_due=true`).loginAs(user)
    const inList = listed.body().data.items.find((c: any) => c.id === customer.id)
    assert.containsSubset(inList, { total_due: '4500.00', booking_due: '0.00' })
  })

  test('a booking without payments can be cancelled', async ({ client }) => {
    const { user, brick, customer } = await setup()
    const created = await client
      .post(`${API}/sales`)
      .loginAs(user)
      .json({
        type: 'booking',
        customer_id: customer.id,
        items: [{ product_id: brick.id, quantity: 10 }],
      })
    const cancel = await client.post(`${API}/sales/${created.body().data.id}/cancel`).loginAs(user)
    cancel.assertStatus(200)
    cancel.assertBodyContains({ data: { status: 'cancelled' } })
  })
})

test.group('Sales: customers, list and delete', (group) => {
  group.each.setup(() => testUtils.db().withGlobalTransaction())

  test('inline new customer; duplicate phone returns the existing id', async ({
    client,
    assert,
  }) => {
    const { user, brick, customer } = await setup()

    const ok = await client
      .post(`${API}/sales`)
      .loginAs(user)
      .json({
        type: 'instant',
        new_customer: { name: 'New Buyer', phone: '9811111111', address: 'Habra' },
        items: [{ product_id: brick.id, quantity: 10 }],
      })
    ok.assertStatus(201)
    assert.equal(ok.body().data.customer.name, 'New Buyer')

    const dup = await client
      .post(`${API}/sales`)
      .loginAs(user)
      .json({
        type: 'instant',
        new_customer: { name: 'Someone', phone: customer.phone },
        items: [{ product_id: brick.id, quantity: 10 }],
      })
    dup.assertStatus(422)
    assert.equal(dup.body().data.existing_customer_id, customer.id)

    // Phone is optional; two customers without a phone are fine
    for (const name of ['No Phone A', 'No Phone B']) {
      const noPhone = await client
        .post(`${API}/sales`)
        .loginAs(user)
        .json({
          type: 'instant',
          new_customer: { name },
          items: [{ product_id: brick.id, quantity: 10 }],
        })
      noPhone.assertStatus(201)
      assert.isNull(noPhone.body().data.customer.phone)
    }
  })

  test('list filters and soft delete', async ({ client, assert }) => {
    const { user, brick, customer } = await setup()
    const created = await client
      .post(`${API}/sales`)
      .loginAs(user)
      .json({
        type: 'instant',
        customer_id: customer.id,
        items: [{ product_id: brick.id, quantity: 100 }],
        payment: { amount: 100 },
      })
    const id = created.body().data.id

    const partial = await client.get(`${API}/sales?status=partial&search=Rahim`).loginAs(user)
    assert.include(
      partial.body().data.items.map((s: any) => s.id),
      id
    )
    assert.equal(partial.body().data.items[0].customer.name, 'Rahim Traders')

    await client.delete(`${API}/sales/${id}`).loginAs(user)
    const list = await client.get(`${API}/sales`).loginAs(user)
    assert.notInclude(
      list.body().data.items.map((s: any) => s.id),
      id
    )
    const show = await client.get(`${API}/sales/${id}`).loginAs(user)
    show.assertStatus(404)
  })
})

test.group('Sales: deliveries', (group) => {
  group.each.setup(() => testUtils.db().withGlobalTransaction())

  /** A booking of 500 bricks (6.50) = 3250, booked on 2026-11-01. */
  async function booking(client: any) {
    const ctx = await setup()
    const created = await client
      .post(`${API}/sales`)
      .loginAs(ctx.user)
      .json({
        type: 'booking',
        customer_id: ctx.customer.id,
        sale_date: '2026-11-01',
        items: [{ product_id: ctx.brick.id, quantity: 500 }],
      })
    created.assertStatus(201)
    const sale = created.body().data
    return { ...ctx, sale, itemId: sale.items[0].id as string }
  }

  function deliver(client: any, user: any, saleId: string, body: object) {
    return client.post(`${API}/sales/${saleId}/deliveries`).loginAs(user).json(body)
  }

  test('partial deliveries: amounts, progress and auto delivered', async ({ client, assert }) => {
    const { user, sale, itemId } = await booking(client)

    const first = await deliver(client, user, sale.id, {
      delivered_date: '2026-11-05',
      note: 'First truck',
      items: [{ sale_item_id: itemId, quantity: 100 }],
    })
    first.assertStatus(200)
    assert.containsSubset(first.body().data, {
      status: 'booked',
      delivered_date: null,
      items: [{ delivered_quantity: '100.00' }],
      deliveries: [{ delivered_date: '2026-11-05', amount: '650.00', note: 'First truck' }],
    })
    assert.equal(first.body().data.deliveries[0].created_by.id, user.id)

    await deliver(client, user, sale.id, {
      delivered_date: '2026-11-10',
      items: [{ sale_item_id: itemId, quantity: 250 }],
    }).then((r: any) => r.assertStatus(200))

    const last = await deliver(client, user, sale.id, {
      delivered_date: '2026-11-15',
      items: [{ sale_item_id: itemId, quantity: 150 }],
    })
    last.assertStatus(200)
    const data = last.body().data
    assert.equal(data.status, 'delivered')
    assert.equal(data.delivered_date, '2026-11-15')
    assert.equal(data.items[0].delivered_quantity, '500.00')
    // Newest first
    assert.deepEqual(
      data.deliveries.map((d: any) => [d.delivered_date, d.amount]),
      [
        ['2026-11-15', '975.00'],
        ['2026-11-10', '1625.00'],
        ['2026-11-05', '650.00'],
      ]
    )

    // Deleting a delivery reopens the booking
    const removed = await client
      .delete(`${API}/sales/${sale.id}/deliveries/${data.deliveries[0].id}`)
      .loginAs(user)
    removed.assertStatus(200)
    assert.containsSubset(removed.body().data, {
      status: 'booked',
      delivered_date: null,
      items: [{ delivered_quantity: '350.00' }],
    })
    assert.lengthOf(removed.body().data.deliveries, 2)
  })

  test('delivering more than booked bills the extra', async ({ client, assert }) => {
    const { user, sale, itemId } = await booking(client)

    await deliver(client, user, sale.id, {
      delivered_date: '2026-11-05',
      items: [{ sale_item_id: itemId, quantity: 400 }],
    }).then((r: any) => r.assertStatus(200))

    // 100 left, 150 delivered: the item grows to 550 and the booking is done
    const over = await deliver(client, user, sale.id, {
      delivered_date: '2026-11-06',
      items: [{ sale_item_id: itemId, quantity: 150 }],
    })
    over.assertStatus(200)
    assert.containsSubset(over.body().data, {
      status: 'delivered',
      subtotal: '3575.00',
      total: '3575.00',
      items: [{ quantity: '550.00', line_total: '3575.00', delivered_quantity: '550.00' }],
    })
  })

  test('delivery guards: empty, wrong item, before booking', async ({ client }) => {
    const { user, sale, itemId } = await booking(client)

    const empty = await deliver(client, user, sale.id, {
      items: [{ sale_item_id: itemId, quantity: 0 }],
    })
    empty.assertStatus(400)

    const other = await booking(client)
    const wrong = await deliver(client, user, sale.id, {
      items: [{ sale_item_id: other.itemId, quantity: 1 }],
    })
    wrong.assertStatus(400)

    const early = await deliver(client, user, sale.id, {
      delivered_date: '2026-10-01',
      items: [{ sale_item_id: itemId, quantity: 1 }],
    })
    early.assertStatus(400)
  })

  test('close cuts the bill to what was delivered', async ({ client, assert }) => {
    const { user, sale, itemId, brick } = await booking(client)

    // Nothing delivered yet: close is refused
    const refused = await client.post(`${API}/sales/${sale.id}/close`).loginAs(user)
    refused.assertStatus(400)

    await deliver(client, user, sale.id, {
      delivered_date: '2026-11-05',
      items: [{ sale_item_id: itemId, quantity: 200 }],
    }).then((r: any) => r.assertStatus(200))

    // Cancel is blocked once something is delivered
    const cancel = await client.post(`${API}/sales/${sale.id}/cancel`).loginAs(user)
    cancel.assertStatus(400)

    const closed = await client.post(`${API}/sales/${sale.id}/close`).loginAs(user)
    closed.assertStatus(200)
    assert.containsSubset(closed.body().data, {
      status: 'delivered',
      delivered_date: '2026-11-05',
      subtotal: '1300.00',
      total: '1300.00',
      items: [{ product_id: brick.id, quantity: '200.00', delivered_quantity: '200.00' }],
    })
  })

  test('edit guards: quantity below delivered, sale date after first delivery', async ({
    client,
  }) => {
    const { user, sale, itemId, brick, customer } = await booking(client)
    await deliver(client, user, sale.id, {
      delivered_date: '2026-11-05',
      items: [{ sale_item_id: itemId, quantity: 200 }],
    }).then((r: any) => r.assertStatus(200))

    const base = { customer_id: customer.id }

    const below = await client
      .put(`${API}/sales/${sale.id}`)
      .loginAs(user)
      .json({ ...base, sale_date: '2026-11-01', items: [{ product_id: brick.id, quantity: 150 }] })
    below.assertStatus(400)

    const late = await client
      .put(`${API}/sales/${sale.id}`)
      .loginAs(user)
      .json({ ...base, sale_date: '2026-11-06', items: [{ product_id: brick.id, quantity: 500 }] })
    late.assertStatus(422)

    const fine = await client
      .put(`${API}/sales/${sale.id}`)
      .loginAs(user)
      .json({ ...base, sale_date: '2026-11-01', items: [{ product_id: brick.id, quantity: 600 }] })
    fine.assertStatus(200)
    fine.assertBodyContains({ data: { status: 'booked', total: '3900.00' } })
  })
})
