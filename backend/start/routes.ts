/*
|--------------------------------------------------------------------------
| Routes: all API routes live under /api/v1
|--------------------------------------------------------------------------
*/

import router from '@adonisjs/core/services/router'
import db from '@adonisjs/lucid/services/db'
import { middleware } from '#start/kernel'
import { forgotPasswordThrottle, otpThrottle } from '#start/limiter'
import { ok } from '#helpers/api_response'

const AuthController = () => import('#controllers/auth_controller')
const PasswordResetController = () => import('#controllers/password_reset_controller')
const UsersController = () => import('#controllers/users_controller')
const ProductsController = () => import('#controllers/products_controller')
const CustomersController = () => import('#controllers/customers_controller')
const SalesController = () => import('#controllers/sales_controller')
const SuppliersController = () => import('#controllers/suppliers_controller')
const RawMaterialsController = () => import('#controllers/raw_materials_controller')
const PurchasesController = () => import('#controllers/purchases_controller')
const LaboursController = () => import('#controllers/labours_controller')
const AttendanceController = () => import('#controllers/attendance_controller')
const ExpensesController = () => import('#controllers/expenses_controller')
const ReportsController = () => import('#controllers/reports_controller')
const SettingsController = () => import('#controllers/settings_controller')

/** Every :id style param is a record UUID. */
router.where('id', router.matchers.uuid())

router.get('/', ({ response }) => ok(response, { name: 'FlyAsh API' }))

router
  .group(() => {
    /*
    | Public
    */
    router.get('health', async ({ response }) => {
      await db.rawQuery('SELECT 1')
      return ok(
        response,
        { status: 'ok', db: 'ok', time: new Date().toISOString() },
        'common.healthy'
      )
    })
    router.get('app/version', [SettingsController, 'appVersion'])

    router
      .group(() => {
        router.post('login', [AuthController, 'login'])
        router
          .post('forgot-password', [PasswordResetController, 'forgot'])
          .use(forgotPasswordThrottle)
        router.post('verify-otp', [PasswordResetController, 'verify']).use(otpThrottle)
        router.post('reset-password', [PasswordResetController, 'reset']).use(otpThrottle)
      })
      .prefix('auth')

    /*
    | Authenticated
    */
    router
      .group(() => {
        // Auth & profile
        router.post('auth/logout', [AuthController, 'logout'])
        router.get('auth/me', [AuthController, 'me'])
        router.put('auth/me', [AuthController, 'updateMe'])
        router.put('auth/password', [AuthController, 'changePassword'])
        router.put('auth/preferences', [AuthController, 'updatePreferences'])

        // Users (other users only)
        router.get('users', [UsersController, 'index'])
        router.post('users', [UsersController, 'store'])
        router.get('users/:id', [UsersController, 'show'])
        router.put('users/:id', [UsersController, 'update'])
        router.patch('users/:id/status', [UsersController, 'status'])
        router.put('users/:id/password', [UsersController, 'resetPassword'])

        // Products
        router.get('products', [ProductsController, 'index'])
        router.post('products', [ProductsController, 'store'])
        router.get('products/:id', [ProductsController, 'show'])
        router.put('products/:id', [ProductsController, 'update'])
        router.patch('products/:id/status', [ProductsController, 'status'])
        router.delete('products/:id', [ProductsController, 'destroy'])

        // Customers
        router.get('customers', [CustomersController, 'index'])
        router.post('customers', [CustomersController, 'store'])
        router.get('customers/:id', [CustomersController, 'show'])
        router.put('customers/:id', [CustomersController, 'update'])
        router.patch('customers/:id/status', [CustomersController, 'status'])
        router.delete('customers/:id', [CustomersController, 'destroy'])
        router.get('customers/:id/sales', [SalesController, 'byCustomer'])

        // Sales
        router.get('sales', [SalesController, 'index'])
        router.post('sales', [SalesController, 'store'])
        router.get('sales/:id', [SalesController, 'show'])
        router.put('sales/:id', [SalesController, 'update'])
        router.delete('sales/:id', [SalesController, 'destroy'])
        router.post('sales/:id/deliver', [SalesController, 'deliver'])
        router.post('sales/:id/cancel', [SalesController, 'cancel'])
        router.post('sales/:id/close', [SalesController, 'close'])
        router.post('sales/:id/deliveries', [SalesController, 'addDelivery'])
        router
          .delete('sales/:id/deliveries/:deliveryId', [SalesController, 'deleteDelivery'])
          .where('deliveryId', router.matchers.uuid())
        router.post('sales/:id/payments', [SalesController, 'addPayment'])
        router
          .delete('sales/:id/payments/:paymentId', [SalesController, 'deletePayment'])
          .where('paymentId', router.matchers.uuid())

        // Suppliers
        router.get('suppliers', [SuppliersController, 'index'])
        router.post('suppliers', [SuppliersController, 'store'])
        router.get('suppliers/:id', [SuppliersController, 'show'])
        router.put('suppliers/:id', [SuppliersController, 'update'])
        router.patch('suppliers/:id/status', [SuppliersController, 'status'])
        router.delete('suppliers/:id', [SuppliersController, 'destroy'])
        router.get('suppliers/:id/purchases', [PurchasesController, 'bySupplier'])

        // Raw materials
        router.get('raw-materials', [RawMaterialsController, 'index'])
        router.post('raw-materials', [RawMaterialsController, 'store'])
        router.get('raw-materials/:id', [RawMaterialsController, 'show'])
        router.put('raw-materials/:id', [RawMaterialsController, 'update'])
        router.patch('raw-materials/:id/status', [RawMaterialsController, 'status'])
        router.delete('raw-materials/:id', [RawMaterialsController, 'destroy'])

        // Purchases (raw materials bought from suppliers)
        router.get('purchases', [PurchasesController, 'index'])
        router.post('purchases', [PurchasesController, 'store'])
        router.get('purchases/:id', [PurchasesController, 'show'])
        router.put('purchases/:id', [PurchasesController, 'update'])
        router.delete('purchases/:id', [PurchasesController, 'destroy'])
        router.post('purchases/:id/payments', [PurchasesController, 'addPayment'])
        router
          .delete('purchases/:id/payments/:paymentId', [PurchasesController, 'deletePayment'])
          .where('paymentId', router.matchers.uuid())

        // Labours
        router.get('labours', [LaboursController, 'index'])
        router.post('labours', [LaboursController, 'store'])
        router.get('labours/:id', [LaboursController, 'show'])
        router.put('labours/:id', [LaboursController, 'update'])
        router.patch('labours/:id/status', [LaboursController, 'status'])

        // Attendance
        router.get('attendance', [AttendanceController, 'show'])
        router.put('attendance', [AttendanceController, 'save'])
        router.get('labours/:id/attendance', [AttendanceController, 'labourMonth'])

        // Expenses
        router.get('expenses', [ExpensesController, 'index'])
        router.post('expenses', [ExpensesController, 'store'])
        router.get('expenses/:id', [ExpensesController, 'show'])
        router.put('expenses/:id', [ExpensesController, 'update'])
        router.delete('expenses/:id', [ExpensesController, 'destroy'])
        router.get('expense-categories', [ExpensesController, 'categories'])

        // Dashboard & reports
        router.get('dashboard', [ReportsController, 'dashboard'])
        router.get('reports/sales', [ReportsController, 'sales'])
        router.get('reports/dues', [ReportsController, 'dues'])
        router.get('reports/supplier-dues', [ReportsController, 'supplierDues'])
        router.get('reports/expenses', [ReportsController, 'expenses'])
        router.get('reports/net-profit', [ReportsController, 'netProfit'])
        router.get('reports/collections', [ReportsController, 'collections'])

        // Settings
        router.get('settings/factory', [SettingsController, 'factory'])
        router.put('settings/factory', [SettingsController, 'updateFactory'])
      })
      .use(middleware.auth())
  })
  .prefix('/api/v1')
