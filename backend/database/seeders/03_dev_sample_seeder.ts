import { BaseSeeder } from '@adonisjs/lucid/seeders'
import { DateTime } from 'luxon'
import User from '#models/user'
import Product from '#models/product'
import Customer from '#models/customer'
import Labour from '#models/labour'
import Attendance from '#models/attendance'
import Expense from '#models/expense'
import Sale from '#models/sale'
import SaleService from '#services/sale_service'
import Supplier from '#models/supplier'
import RawMaterial from '#models/raw_material'
import Purchase from '#models/purchase'
import PurchaseService from '#services/purchase_service'
import { now, today } from '#helpers/dates'

/**
 * Sample data for building the app (development only).
 * Runs once: skipped when products already exist.
 */
export default class extends BaseSeeder {
  static environment = ['development']

  /** Small deterministic random generator so every run gives the same data */
  private seed = 42
  private random() {
    this.seed = (this.seed * 16807) % 2147483647
    return (this.seed - 1) / 2147483646
  }
  private pick<T>(items: T[]): T {
    return items[Math.floor(this.random() * items.length)]
  }
  private int(min: number, max: number) {
    return Math.floor(this.random() * (max - min + 1)) + min
  }

  async run() {
    if (await Product.first()) {
      console.log('Sample data already exists, skipping')
      return
    }

    const firstUser = await User.query().orderBy('id').first()
    const userId = firstUser?.id ?? null
    const days = (n: number) => now().minus({ days: n }).toISODate()!

    // Products
    const products = await Product.createMany([
      {
        name: 'Fly Ash Brick 9×4×3',
        defaultPrice: '6.50',
        isActive: true,
        createdBy: userId,
      },
      {
        name: 'Fly Ash Brick 9×4×2.5',
        defaultPrice: '5.80',
        isActive: true,
        createdBy: userId,
      },
      {
        name: 'Hollow Block 16×8×8',
        defaultPrice: '42.00',
        isActive: true,
        createdBy: userId,
      },
      {
        name: 'Solid Block 12×8×6',
        defaultPrice: '34.00',
        isActive: true,
        createdBy: userId,
      },
      {
        name: 'Paver Block',
        defaultPrice: '14.00',
        isActive: false,
        createdBy: userId,
      },
    ])
    const sellable = products.filter((p) => p.isActive)

    // Customers
    const firstNames = [
      'Rahim',
      'Karim',
      'Sujit',
      'Amit',
      'Bikash',
      'Tapas',
      'Rafiq',
      'Subrata',
      'Anil',
      'Monirul',
    ]
    const lastNames = ['Sheikh', 'Mondal', 'Das', 'Ghosh', 'Biswas', 'Sarkar', 'Ali', 'Roy']
    const places = ['Barasat', 'Habra', 'Bongaon', 'Madhyamgram', 'Basirhat', 'Ashoknagar']
    const customers: Customer[] = []
    for (let i = 0; i < 30; i++) {
      customers.push(
        await Customer.create({
          name: `${this.pick(firstNames)} ${this.pick(lastNames)}${i % 4 === 0 ? ' Traders' : ''}`,
          phone: `98${String(30000000 + i * 7919).padStart(8, '0')}`,
          address: `${this.pick(places)}, North 24 Parganas`,
          isActive: true,
          createdBy: userId,
        })
      )
    }

    // Sales over the last 60 days
    for (let i = 0; i < 80; i++) {
      const saleDate = days(this.int(0, 60))
      const isBooking = this.random() < 0.25
      const items = Array.from({ length: this.int(1, 2) }, () => {
        const product = this.pick(sellable)
        return {
          product_id: product.id,
          quantity: Number(product.defaultPrice) > 20 ? this.int(50, 500) : this.int(1, 10) * 1000,
        }
      })
      const uniqueItems = items.filter(
        (item, index) => items.findIndex((x) => x.product_id === item.product_id) === index
      )

      const id = await SaleService.create(
        {
          type: isBooking ? 'booking' : 'instant',
          customer_id: this.pick(customers).id,
          sale_date: saleDate,
          items: uniqueItems,
          transport_charge: this.random() < 0.5 ? this.pick([500, 800, 1200, 1500]) : 0,
          discount: this.random() < 0.2 ? this.pick([100, 200, 500]) : 0,
        },
        userId
      )

      const sale = await Sale.findOrFail(id)
      const roll = this.random()
      const amount =
        roll < 0.5 ? Number(sale.total) : roll < 0.8 ? Math.floor(Number(sale.total) * 0.4) : 0
      if (amount > 0) {
        await SaleService.addPayment(
          sale,
          { amount, payment_date: saleDate, method: this.pick(['cash', 'cash', 'upi', 'bank']) },
          userId
        )
      }

      // Most past bookings have been delivered
      await sale.refresh()
      const deliveredDate = DateTime.fromISO(saleDate)
        .plus({ days: this.int(2, 10) })
        .toISODate()!
      if (isBooking && deliveredDate <= today() && this.random() < 0.8) {
        await SaleService.deliver(sale, deliveredDate)
      }
    }

    // Labours with ~2 months of attendance
    const labourNames = [
      'Kartik Mondal',
      'Sujit Das',
      'Bablu Sheikh',
      'Rajesh Roy',
      'Habib Ali',
      'Gopal Ghosh',
      'Samir Biswas',
      'Nitai Sarkar',
      'Abdul Karim',
      'Pintu Das',
      'Ratan Mondal',
      'Asit Roy',
    ]
    const labours: Labour[] = []
    for (const [index, name] of labourNames.entries()) {
      labours.push(
        await Labour.create({
          name,
          phone: `91${String(20000000 + index * 104729).padStart(8, '0')}`,
          joiningDate: days(75),
          isActive: true,
          createdBy: userId,
        })
      )
    }
    for (let d = 60; d >= 1; d--) {
      const date = days(d)
      for (const labour of labours) {
        if (this.random() >= 0.88) continue // absent: no row
        await Attendance.create({
          labourId: labour.id,
          date,
          createdBy: userId,
        })
      }
    }

    // Suppliers, raw materials and purchases over the last 60 days
    // The migration adds Fly Ash, Cement and Stone Dust; give them prices and add Sand
    const prices: Record<string, string> = {
      'Fly Ash': '900.00',
      'Cement': '380.00',
      'Stone Dust': '1100.00',
    }
    for (const material of await RawMaterial.all()) {
      if (prices[material.name]) {
        material.defaultPrice = prices[material.name]
        await material.save()
      }
    }
    await RawMaterial.create({ name: 'Sand', defaultPrice: '1500.00', isActive: true })
    const materials = await RawMaterial.all()
    const suppliers = await Supplier.createMany(
      [
        ['Bandel Power Ash Supply', 'Bandel'],
        ['Maa Tara Cement Agency', 'Barasat'],
        ['Ganga Stone Crusher', 'Habra'],
        ['Roy Sand Supplier', 'Bongaon'],
        ['Sheikh Building Materials', 'Basirhat'],
      ].map(([name, place], index) => ({
        name,
        phone: `97${String(40000000 + index * 15485).padStart(8, '0')}`,
        address: `${place}, West Bengal`,
        isActive: true,
        createdBy: userId,
      }))
    )
    for (let i = 0; i < 25; i++) {
      const purchaseDate = days(this.int(0, 60))
      const material = this.pick(materials)
      const id = await PurchaseService.create(
        {
          supplier_id: this.pick(suppliers).id,
          purchase_date: purchaseDate,
          items: [
            {
              raw_material_id: material.id,
              quantity: material.name === 'Cement' ? this.int(5, 20) * 10 : this.int(2, 12),
            },
          ],
          transport_charge: this.random() < 0.6 ? this.pick([1000, 1500, 2500]) : 0,
        },
        userId
      )
      const purchase = await Purchase.findOrFail(id)
      const roll = this.random()
      const amount =
        roll < 0.5
          ? Number(purchase.total)
          : roll < 0.8
            ? Math.floor(Number(purchase.total) * 0.5)
            : 0
      if (amount > 0) {
        await PurchaseService.addPayment(
          purchase,
          { amount, payment_date: purchaseDate, method: this.pick(['cash', 'upi', 'bank']) },
          userId
        )
      }
    }

    // Expenses
    const notes: Record<string, string[]> = {
      'Labour Tiffin': ['Tiffin for labours', 'Tea and snacks'],
      'Machine Repair': ['Mixer belt changed', 'Press machine repair', 'Welding work'],
      'Diesel': ['Diesel for generator', 'Diesel for tractor'],
      'Electricity Bill': ['Monthly electricity bill'],
      'Transport': ['Truck hire for delivery', 'Tractor hire'],
      'Others': ['Office supplies', 'Miscellaneous'],
    }
    for (let i = 0; i < 50; i++) {
      const category = this.pick(Object.keys(notes))
      await Expense.create({
        category,
        expenseDate: days(this.int(0, 60)),
        amount: String(this.int(2, 60) * 50) + '.00',
        note: this.pick(notes[category]),
        createdBy: userId,
      })
    }

    console.log(
      'Sample data created: 5 products, 30 customers, 80 sales, 12 labours, 5 suppliers, 25 purchases, 50 expenses'
    )
  }
}
