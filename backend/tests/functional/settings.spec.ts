import { test } from '@japa/runner'
import testUtils from '@adonisjs/core/services/test_utils'
import AppVersion from '#models/app_version'
import Product from '#models/product'
import Customer from '#models/customer'
import RawMaterial from '#models/raw_material'
import Supplier from '#models/supplier'
import { API, createUser } from '#tests/helpers'

test.group('Settings', (group) => {
  group.each.setup(() => testUtils.db().withGlobalTransaction())

  test('factory profile: read, update, invoice prefix used by new sales', async ({
    client,
    assert,
  }) => {
    const user = await createUser()

    const read = await client.get(`${API}/settings/factory`).loginAs(user)
    read.assertStatus(200)
    assert.property(read.body().data, 'factory_name')

    const updated = await client.put(`${API}/settings/factory`).loginAs(user).json({
      factory_name: 'Maa Tara Fly Ash Bricks',
      phone: '9833333333',
      address: 'Barasat',
      invoice_prefix: 'mt-',
      purchase_prefix: 'mp-',
    })
    updated.assertBodyContains({
      data: {
        factory_name: 'Maa Tara Fly Ash Bricks',
        invoice_prefix: 'MT-',
        purchase_prefix: 'MP-',
      },
    })

    const product = await Product.create({
      name: 'P',
      defaultPrice: '2.00',
      isActive: true,
    })
    const customer = await Customer.create({ name: 'C', phone: '9844444444', isActive: true })
    const sale = await client
      .post(`${API}/sales`)
      .loginAs(user)
      .json({
        type: 'instant',
        customer_id: customer.id,
        items: [{ product_id: product.id, quantity: 1 }],
      })
    assert.match(sale.body().data.invoice_no, /^MT-\d{6}$/)

    const material = await RawMaterial.create({ name: 'M', defaultPrice: '5.00', isActive: true })
    const supplier = await Supplier.create({ name: 'S', phone: '9855555555', isActive: true })
    const purchase = await client
      .post(`${API}/purchases`)
      .loginAs(user)
      .json({ supplier_id: supplier.id, items: [{ raw_material_id: material.id, quantity: 1 }] })
    assert.match(purchase.body().data.purchase_no, /^MP-\d{6}$/)
  })

  test('factory profile: optional GST number (checked, upper case, clearable)', async ({
    client,
    assert,
  }) => {
    const user = await createUser()
    const put = (gst: string | null) =>
      client.put(`${API}/settings/factory`).loginAs(user).json({
        factory_name: 'Maa Tara Fly Ash Bricks',
        gst_number: gst,
      })

    const saved = await put('19abcde1234f1z5')
    saved.assertStatus(200)
    assert.equal(saved.body().data.gst_number, '19ABCDE1234F1Z5')

    const bad = await put('12345')
    bad.assertStatus(422)
    assert.include(JSON.stringify(bad.body()), 'GSTIN')

    const cleared = await put(null)
    assert.isNull(cleared.body().data.gst_number)

    const withoutField = await client
      .put(`${API}/settings/factory`)
      .loginAs(user)
      .json({ factory_name: 'Maa Tara Fly Ash Bricks' })
    assert.isNull(withoutField.body().data.gst_number)
  })
})

test.group('App version', (group) => {
  group.each.setup(() => testUtils.db().withGlobalTransaction())

  test('no release yet', async ({ client }) => {
    const response = await client.get(`${API}/app/version?platform=windows&build=1`)
    response.assertStatus(200)
    response.assertBodyContains({ data: { update_available: false, force_update: false } })
  })

  test('optional and forced updates', async ({ client, assert }) => {
    await AppVersion.create({
      platform: 'android',
      versionName: '1.2.0',
      buildNumber: 12,
      minSupportedBuild: 10,
      downloadUrl: 'https://example.com/flyash-1.2.0.apk',
      releaseNotes: 'New reports',
      isActive: true,
    })

    const optional = (await client.get(`${API}/app/version?platform=android&build=11`)).body().data
    assert.containsSubset(optional, {
      latest_version: '1.2.0',
      update_available: true,
      force_update: false,
    })

    const forced = (await client.get(`${API}/app/version?platform=android&build=9`)).body().data
    assert.containsSubset(forced, { update_available: true, force_update: true })

    const current = (await client.get(`${API}/app/version?platform=android&build=12`)).body().data
    assert.containsSubset(current, { update_available: false, force_update: false })
  })
})
