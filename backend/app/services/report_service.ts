import db from '@adonisjs/lucid/services/db'
import { DateTime } from 'luxon'
import { fromPaise, money, toPaise } from '#helpers/money'

/** Instant (not deleted) sales made in [from, to]: they are delivered at once. */
function instantSales(from: string, to: string) {
  return db
    .from('sales')
    .whereNull('sales.deleted_at')
    .where('sales.type', 'instant')
    .where('sales.status', 'delivered')
    .whereBetween('sales.delivered_date', [from, to])
}

/**
 * Deliveries of (not deleted, not cancelled) bookings made in [from, to].
 * A booking's revenue counts on each delivery's date, in proportion
 * (`sale_deliveries.amount` is the delivery's share of the total, with tax).
 */
function bookingDeliveries(from: string, to: string) {
  return db
    .from('sale_deliveries')
    .join('sales', 'sales.id', 'sale_deliveries.sale_id')
    .whereNull('sales.deleted_at')
    .where('sales.type', 'booking')
    .whereNot('sales.status', 'cancelled')
    .whereBetween('sale_deliveries.delivered_date', [from, to])
}

/** Sales revenue (with tax) in [from, to]: instant sales + booking deliveries. */
export async function salesRevenue(from: string, to: string) {
  const instant = await instantSales(from, to)
    .count('* as count')
    .sum('sales.total as amount')
    .first()
  const booking = await bookingDeliveries(from, to)
    .countDistinct('sale_deliveries.sale_id as count')
    .sum('sale_deliveries.amount as amount')
    .first()
  return {
    count: Number(instant?.count ?? 0) + Number(booking?.count ?? 0),
    paise: toPaise(instant?.amount) + toPaise(booking?.amount),
  }
}

/** Raw material purchases (not deleted) in [from, to], in paise, by purchase date. */
export async function purchasesTotal(from: string, to: string) {
  const row = await db
    .from('purchases')
    .whereNull('deleted_at')
    .whereBetween('purchase_date', [from, to])
    .sum('total as total')
    .first()
  return toPaise(row?.total)
}

/** A DATE column as 'YYYY-MM-DD' (drivers may return a Date). */
function dateKey(value: unknown) {
  if (value instanceof Date) return DateTime.fromJSDate(value).toISODate()!
  return String(value).slice(0, 10)
}

/**
 * Reports (01-PRD §5.10, 05-Backend-Schema §5.9).
 * Instant sales count on the sale date, bookings on each delivery's date
 * (in proportion); collections on the payment date.
 */
export default class ReportService {
  static async sales(from: string, to: string) {
    const totals = await salesRevenue(from, to)

    const instantByProduct = await instantSales(from, to)
      .join('sale_items', 'sale_items.sale_id', 'sales.id')
      .groupBy('sale_items.product_id')
      .select('sale_items.product_id')
      .max('sale_items.product_name as product_name')
      .sum('sale_items.quantity as quantity')
      .sum('sale_items.line_total as amount')
    const bookingByProduct = await bookingDeliveries(from, to)
      .join('sale_delivery_items', 'sale_delivery_items.sale_delivery_id', 'sale_deliveries.id')
      .join('sale_items', 'sale_items.id', 'sale_delivery_items.sale_item_id')
      .groupBy('sale_items.product_id')
      .select('sale_items.product_id')
      .max('sale_items.product_name as product_name')
      .sum('sale_delivery_items.quantity as quantity')
      .sum('sale_delivery_items.line_total as amount')

    // Quantities and amounts in hundredths, so the sums stay exact.
    const products = new Map<string, { name: string; quantity: number; amount: number }>()
    for (const row of [...instantByProduct, ...bookingByProduct]) {
      const current = products.get(row.product_id)
      if (current) {
        current.quantity += toPaise(row.quantity)
        current.amount += toPaise(row.amount)
      } else {
        products.set(row.product_id, {
          name: row.product_name,
          quantity: toPaise(row.quantity),
          amount: toPaise(row.amount),
        })
      }
    }

    const instantDaily = await instantSales(from, to)
      .groupBy('sales.delivered_date')
      .select('sales.delivered_date as date')
      .sum('sales.total as amount')
    const bookingDaily = await bookingDeliveries(from, to)
      .groupBy('sale_deliveries.delivered_date')
      .select('sale_deliveries.delivered_date as date')
      .sum('sale_deliveries.amount as amount')

    const days = new Map<string, number>()
    for (const row of [...instantDaily, ...bookingDaily]) {
      const key = dateKey(row.date)
      days.set(key, (days.get(key) ?? 0) + toPaise(row.amount))
    }

    return {
      from,
      to,
      count: totals.count,
      amount: fromPaise(totals.paise),
      by_product: [...products.entries()]
        .sort(([, a], [, b]) => b.amount - a.amount)
        .map(([productId, row]) => ({
          product_id: productId,
          product_name: row.name,
          quantity: fromPaise(row.quantity),
          amount: fromPaise(row.amount),
        })),
      daily: [...days.entries()]
        .sort(([a], [b]) => a.localeCompare(b))
        .map(([date, paise]) => ({ date, amount: fromPaise(paise) })),
    }
  }

  /** Customers with dues on delivered sales and open bookings, highest first. */
  static async dues(page: number, limit: number) {
    const query = db
      .from('sales')
      .join('customers', 'customers.id', 'sales.customer_id')
      .whereNull('sales.deleted_at')
      .whereIn('sales.status', ['delivered', 'booked'])
      .where('sales.due_amount', '>', 0)
      .groupBy('customers.id', 'customers.name', 'customers.phone')
      .select('customers.id as customer_id', 'customers.name', 'customers.phone')
      .sum('sales.due_amount as total_due')
      .min('sales.sale_date as oldest_due_date')
      .count('sales.id as sales_count')
      .orderBy('total_due', 'desc')

    const rows = await query
    const grandTotal = rows.reduce((sum, row) => sum + toPaise(row.total_due), 0)
    const items = rows.slice((page - 1) * limit, page * limit).map((row) => ({
      customer_id: row.customer_id,
      name: row.name,
      phone: row.phone,
      total_due: money(row.total_due),
      oldest_due_date: row.oldest_due_date,
      sales_count: Number(row.sales_count),
    }))

    return {
      items,
      page,
      limit,
      total: rows.length,
      last_page: Math.max(1, Math.ceil(rows.length / limit)),
      grand_total: fromPaise(grandTotal),
    }
  }

  static async expenses(from: string, to: string) {
    const rows = await db
      .from('expenses')
      .whereBetween('expense_date', [from, to])
      .groupBy('category')
      .select('category')
      .sum('amount as amount')
      .orderBy('amount', 'desc')

    const total = rows.reduce((sum, row) => sum + toPaise(row.amount), 0)
    return {
      from,
      to,
      total: fromPaise(total),
      by_category: rows.map((row) => ({
        name: row.category,
        amount: money(row.amount),
        percent: total === 0 ? 0 : Math.round((toPaise(row.amount) / total) * 1000) / 10,
      })),
    }
  }

  /**
   * Suppliers the factory still owes (purchase dues), highest first.
   * Deleted purchases do not count.
   */
  static async supplierDues(page: number, limit: number) {
    const rows = await db
      .from('purchases')
      .join('suppliers', 'suppliers.id', 'purchases.supplier_id')
      .whereNull('purchases.deleted_at')
      .where('purchases.due_amount', '>', 0)
      .groupBy('suppliers.id', 'suppliers.name', 'suppliers.phone')
      .select('suppliers.id as supplier_id', 'suppliers.name', 'suppliers.phone')
      .sum('purchases.due_amount as total_due')
      .min('purchases.purchase_date as oldest_due_date')
      .count('purchases.id as purchases_count')
      .orderBy('total_due', 'desc')

    const grandTotal = rows.reduce((sum, row) => sum + toPaise(row.total_due), 0)
    const items = rows.slice((page - 1) * limit, page * limit).map((row) => ({
      supplier_id: row.supplier_id,
      name: row.name,
      phone: row.phone,
      total_due: money(row.total_due),
      oldest_due_date: dateKey(row.oldest_due_date),
      purchases_count: Number(row.purchases_count),
    }))

    return {
      items,
      page,
      limit,
      total: rows.length,
      last_page: Math.max(1, Math.ceil(rows.length / limit)),
      grand_total: fromPaise(grandTotal),
    }
  }

  /** Net profit = sales − purchases − expenses, with a monthly series. */
  static async netProfit(from: string, to: string) {
    const total = await this.netProfitFor(from, to)

    const monthly = []
    let cursor = DateTime.fromISO(from).startOf('month')
    while (cursor.toISODate()! <= to) {
      const start = [from, cursor.toISODate()!].sort().at(-1)!
      const end = [to, cursor.endOf('month').toISODate()!].sort()[0]
      monthly.push({ month: cursor.toFormat('yyyy-MM'), ...(await this.netProfitFor(start, end)) })
      cursor = cursor.plus({ months: 1 })
    }

    return { from, to, ...total, monthly }
  }

  /** Money received from customers (by payment date). */
  static async collections(from: string, to: string) {
    const base = () =>
      db
        .from('sale_payments')
        .join('sales', 'sales.id', 'sale_payments.sale_id')
        .whereNull('sales.deleted_at')
        .whereBetween('sale_payments.payment_date', [from, to])

    const total = await base().sum('sale_payments.amount as total').first()
    const byMethod = await base()
      .groupBy('sale_payments.method')
      .select('sale_payments.method')
      .sum('sale_payments.amount as amount')
      .orderBy('amount', 'desc')
    const daily = await base()
      .groupBy('sale_payments.payment_date')
      .select('sale_payments.payment_date as date')
      .sum('sale_payments.amount as amount')
      .orderBy('date', 'asc')

    return {
      from,
      to,
      total: money(total?.total),
      by_method: byMethod.map((row) => ({ method: row.method, amount: money(row.amount) })),
      daily: daily.map((row) => ({ date: row.date, amount: money(row.amount) })),
    }
  }

  /**
   * Net profit = sales (with tax; instant sales on the sale date, bookings
   * on each delivery's date) − purchases (full total on the purchase date,
   * paid or not) − expenses.
   */
  private static async netProfitFor(from: string, to: string) {
    const sales = await salesRevenue(from, to)
    const purchasesPaise = await purchasesTotal(from, to)
    const expenses = await db
      .from('expenses')
      .whereBetween('expense_date', [from, to])
      .sum('amount as total')
      .first()
    const salesTotal = sales.paise
    const expenseTotal = toPaise(expenses?.total)
    return {
      sales: fromPaise(salesTotal),
      purchases: fromPaise(purchasesPaise),
      expenses: fromPaise(expenseTotal),
      net_profit: fromPaise(salesTotal - purchasesPaise - expenseTotal),
    }
  }
}
