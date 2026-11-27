import { test } from '@japa/runner'
import testUtils from '@adonisjs/core/services/test_utils'
import Product from '#models/product'
import Customer from '#models/customer'
import RawMaterial from '#models/raw_material'
import Supplier from '#models/supplier'
import { API, createUser } from '#tests/helpers'

/**
 * October 2026 sample:
 *  - instant sale 10 Oct: 1000 × 6.50 = 6500, paid 1000 UPI
 *  - booking 11 Oct delivered 20 Oct: 2000 × 6.50 = 13000, advance 3000 cash
 *  - booking 12 Oct not delivered (100 × 6.50 = 650 due): excluded from
 *    sales, but its due counts in dues (owed on delivery)
 *  - expense 15 Oct: 850
 *  - purchase 18 Oct: 4 × 500 = 2000, paid 500 (1500 owed to the supplier)
 */
async function seedOctober(client: any) {
  const user = await createUser()
  const brick = await Product.create({
    name: 'Report Brick',
    defaultPrice: '6.50',
    isActive: true,
  })
  const customer = await Customer.create({
    name: 'Report Customer',
    phone: '9822222222',
    isActive: true,
  })

  await client
    .post(`${API}/sales`)
    .loginAs(user)
    .json({
      type: 'instant',
      customer_id: customer.id,
      sale_date: '2026-10-10',
      items: [{ product_id: brick.id, quantity: 1000 }],
      payment: { amount: 1000, method: 'upi' },
    })

  const booking = await client
    .post(`${API}/sales`)
    .loginAs(user)
    .json({
      type: 'booking',
      customer_id: customer.id,
      sale_date: '2026-10-11',
      items: [{ product_id: brick.id, quantity: 2000 }],
      payment: { amount: 3000, method: 'cash' },
    })
  await client
    .post(`${API}/sales/${booking.body().data.id}/deliver`)
    .loginAs(user)
    .json({ delivered_date: '2026-10-20' })

  await client
    .post(`${API}/sales`)
    .loginAs(user)
    .json({
      type: 'booking',
      customer_id: customer.id,
      sale_date: '2026-10-12',
      items: [{ product_id: brick.id, quantity: 100 }],
    })

  await client.post(`${API}/expenses`).loginAs(user).json({
    category: 'Report Cat',
    expense_date: '2026-10-15',
    amount: 850,
  })

  const material = await RawMaterial.create({
    name: 'Report Ash',
    defaultPrice: '500.00',
    isActive: true,
  })
  const supplier = await Supplier.create({
    name: 'Report Supplier',
    phone: '9766666666',
    isActive: true,
  })
  await client
    .post(`${API}/purchases`)
    .loginAs(user)
    .json({
      supplier_id: supplier.id,
      purchase_date: '2026-10-18',
      items: [{ raw_material_id: material.id, quantity: 4 }],
      payment: { amount: 500, method: 'cash' },
    })

  return { user, customer, supplier }
}

test.group('Reports', (group) => {
  group.each.setup(() => testUtils.db().withGlobalTransaction())

  test('sales, dues, expenses, collections and net profit add up', async ({ client, assert }) => {
    const { user, customer } = await seedOctober(client)
    const range = 'from=2026-10-01&to=2026-10-31'

    const sales = (await client.get(`${API}/reports/sales?${range}`).loginAs(user)).body().data
    assert.containsSubset(sales, {
      count: 2,
      amount: '19500.00',
    })
    assert.notProperty(sales, 'profit')
    assert.containsSubset(sales.by_product[0], {
      quantity: '3000.00',
      amount: '19500.00',
    })
    assert.deepEqual(
      sales.daily.map((d: any) => d.date),
      ['2026-10-10', '2026-10-20']
    )

    const dues = (await client.get(`${API}/reports/dues`).loginAs(user)).body().data
    const row = dues.items.find((d: any) => d.customer_id === customer.id)
    assert.containsSubset(row, {
      total_due: '16150.00',
      oldest_due_date: '2026-10-10',
      sales_count: 3,
    })

    const expenses = (await client.get(`${API}/reports/expenses?${range}`).loginAs(user)).body()
      .data
    assert.equal(expenses.total, '850.00')
    assert.containsSubset(expenses.by_category[0], { name: 'Report Cat', percent: 100 })

    const collections = (
      await client.get(`${API}/reports/collections?${range}`).loginAs(user)
    ).body().data
    assert.equal(collections.total, '4000.00')
    assert.sameDeepMembers(collections.by_method, [
      { method: 'cash', amount: '3000.00' },
      { method: 'upi', amount: '1000.00' },
    ])

    const net = (
      await client.get(`${API}/reports/net-profit?from=2026-09-01&to=2026-10-31`).loginAs(user)
    ).body().data
    // sales (with tax) 19500 − purchases 2000 − expenses 850
    assert.containsSubset(net, {
      sales: '19500.00',
      purchases: '2000.00',
      expenses: '850.00',
      net_profit: '16650.00',
    })
    assert.notProperty(net, 'wages')
    assert.deepEqual(
      net.monthly.map((m: any) => [m.month, m.net_profit]),
      [
        ['2026-09', '0.00'],
        ['2026-10', '16650.00'],
      ]
    )
  })

  test('supplier dues list what the factory still owes', async ({ client, assert }) => {
    const { user, supplier } = await seedOctober(client)
    const dues = (await client.get(`${API}/reports/supplier-dues`).loginAs(user)).body().data
    const row = dues.items.find((d: any) => d.supplier_id === supplier.id)
    assert.containsSubset(row, {
      name: 'Report Supplier',
      total_due: '1500.00',
      oldest_due_date: '2026-10-18',
      purchases_count: 1,
    })
    assert.properties(dues, ['page', 'limit', 'total', 'last_page', 'grand_total'])
  })

  test('net profit counts sales with tax', async ({ client, assert }) => {
    const user = await createUser()
    const product = await client
      .post(`${API}/products`)
      .loginAs(user)
      .json({ name: 'Tax Brick', default_price: 10 })
    await client
      .post(`${API}/sales`)
      .loginAs(user)
      .json({
        type: 'instant',
        new_customer: { name: 'Tax Buyer', phone: '9811112222' },
        sale_date: '2026-09-10',
        items: [{ product_id: product.body().data.id, quantity: 100 }],
        tax_percent: 5,
      })
    const net = (
      await client.get(`${API}/reports/net-profit?from=2026-09-01&to=2026-09-30`).loginAs(user)
    ).body().data
    // 1000 + 5 % tax = 1050, all counted as sales
    assert.containsSubset(net, { sales: '1050.00', net_profit: '1050.00' })
  })

  test('booking revenue is counted on each delivery date, in proportion', async ({
    client,
    assert,
  }) => {
    const user = await createUser()
    const product = await client
      .post(`${API}/products`)
      .loginAs(user)
      .json({ name: 'Split Brick', default_price: 10 })
    // 1000 × 10 = 10000 + 10 % tax = 11000
    const booking = await client
      .post(`${API}/sales`)
      .loginAs(user)
      .json({
        type: 'booking',
        new_customer: { name: 'Split Buyer', phone: '9833334444' },
        sale_date: '2026-09-01',
        items: [{ product_id: product.body().data.id, quantity: 1000 }],
        tax_percent: 10,
      })
    const sale = booking.body().data
    for (const [date, quantity] of [
      ['2026-09-05', 400],
      ['2026-10-03', 600],
    ] as const) {
      const r = await client
        .post(`${API}/sales/${sale.id}/deliveries`)
        .loginAs(user)
        .json({ delivered_date: date, items: [{ sale_item_id: sale.items[0].id, quantity }] })
      r.assertStatus(200)
    }

    const sept = (
      await client.get(`${API}/reports/sales?from=2026-09-01&to=2026-09-30`).loginAs(user)
    ).body().data
    assert.containsSubset(sept, { count: 1, amount: '4400.00' })
    assert.containsSubset(sept.by_product[0], { quantity: '400.00', amount: '4000.00' })
    assert.deepEqual(
      sept.daily.map((d: any) => [d.date, d.amount]),
      [['2026-09-05', '4400.00']]
    )

    const oct = (
      await client.get(`${API}/reports/sales?from=2026-10-01&to=2026-10-31`).loginAs(user)
    ).body().data
    assert.containsSubset(oct, { count: 1, amount: '6600.00' })

    const net = (
      await client.get(`${API}/reports/net-profit?from=2026-09-01&to=2026-10-31`).loginAs(user)
    ).body().data
    assert.equal(net.sales, '11000.00')
  })

  test('dashboard returns every card', async ({ client, assert }) => {
    const user = await createUser()
    const response = await client.get(`${API}/dashboard`).loginAs(user)
    response.assertStatus(200)
    assert.properties(response.body().data, [
      'today_sales',
      'total_due',
      'deliveries_today',
      'present_today',
      'labours_total',
      'month_expenses',
      'month_purchases',
      'supplier_due',
      'recent_sales',
    ])
  })

  test('from after to is rejected', async ({ client }) => {
    const user = await createUser()
    const response = await client
      .get(`${API}/reports/sales?from=2026-10-31&to=2026-10-01`)
      .loginAs(user)
    response.assertStatus(422)
  })
})
