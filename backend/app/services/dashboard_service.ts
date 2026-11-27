import db from '@adonisjs/lucid/services/db'
import Sale from '#models/sale'
import Labour from '#models/labour'
import { fromPaise, money } from '#helpers/money'
import { purchasesTotal, salesRevenue } from '#services/report_service'
import { startOfMonth, today } from '#helpers/dates'

/**
 * Every dashboard number in one call (01-PRD §6.5).
 */
export default class DashboardService {
  static async get() {
    const date = today()
    const notDeletedSales = () => db.from('sales').whereNull('deleted_at')

    // Instant sales on the sale date, bookings on each delivery's date.
    const todaySales = await salesRevenue(date, date)

    // Delivered sales and open bookings, like the customer list's dues.
    const due = await notDeletedSales()
      .whereIn('status', ['delivered', 'booked'])
      .sum('due_amount as total')
      .first()

    // Only actual deliveries count; bookings have no planned delivery date.
    const deliveriesToday = await db
      .from('sale_deliveries')
      .join('sales', 'sales.id', 'sale_deliveries.sale_id')
      .where('sale_deliveries.delivered_date', date)
      .whereNull('sales.deleted_at')
      .whereNot('sales.status', 'cancelled')
      .count('* as count')
      .first()

    const present = await db.from('attendances').where('date', date).count('* as count').first()

    const labours = await Labour.activeOn(Labour.query(), date).count('* as total')

    const expenses = await db
      .from('expenses')
      .whereBetween('expense_date', [startOfMonth(), date])
      .sum('amount as total')
      .first()

    // Raw material purchases this month and what the factory still owes suppliers.
    const monthPurchases = await purchasesTotal(startOfMonth(), date)
    const supplierDue = await db
      .from('purchases')
      .whereNull('deleted_at')
      .sum('due_amount as total')
      .first()

    const recentSales = await Sale.query()
      .withScopes((scopes) => scopes.notDeleted())
      .preload('customer', (q) => q.select('id', 'name', 'phone'))
      .orderBy('id', 'desc')
      .limit(5)

    return {
      date,
      today_sales: { amount: fromPaise(todaySales.paise), count: todaySales.count },
      total_due: money(due?.total),
      deliveries_today: Number(deliveriesToday?.count ?? 0),
      present_today: Number(present?.count ?? 0),
      labours_total: Number(labours[0]?.$extras.total ?? 0),
      month_expenses: money(expenses?.total),
      month_purchases: fromPaise(monthPurchases),
      supplier_due: money(supplierDue?.total),
      recent_sales: recentSales,
    }
  }
}
