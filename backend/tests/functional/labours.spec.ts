import { test } from '@japa/runner'
import Attendance from '#models/attendance'
import testUtils from '@adonisjs/core/services/test_utils'
import { API, createUser } from '#tests/helpers'

async function addLabour(client: any, user: any, body: Record<string, unknown>) {
  const response = await client.post(`${API}/labours`).loginAs(user).json(body)
  response.assertStatus(201)
  return response.body().data
}

async function mark(client: any, user: any, date: string, records: any[], onlySaved = false) {
  const response = await client
    .put(`${API}/attendance${onlySaved ? '?rows=saved' : ''}`)
    .loginAs(user)
    .json({ date, records })
  response.assertStatus(200)
  return response.body().data
}

test.group('Labours & attendance', (group) => {
  group.each.setup(() => testUtils.db().withGlobalTransaction())

  test('add labour, list with today status, deactivate', async ({ client, assert }) => {
    const user = await createUser()
    const labour = await addLabour(client, user, {
      name: 'Kartik Mondal',
      joining_date: '2026-10-01',
    })
    assert.containsSubset(labour, { is_active: true, present_today: false })

    const status = await client
      .patch(`${API}/labours/${labour.id}/status`)
      .loginAs(user)
      .json({ is_active: false, left_date: '2026-10-20' })
    status.assertBodyContains({ data: { is_active: false, left_date: '2026-10-20' } })

    const list = await client.get(`${API}/labours?search=Kartik`).loginAs(user)
    assert.equal(list.body().data.items[0].id, labour.id)
  })

  test('attendance day: save, summary, clear, rules', async ({ client, assert }) => {
    const user = await createUser()
    const a = await addLabour(client, user, {
      name: 'A',
      joining_date: '2026-10-01',
    })
    const b = await addLabour(client, user, {
      name: 'B',
      joining_date: '2026-10-01',
    })
    const late = await addLabour(client, user, {
      name: 'Late',
      joining_date: '2026-10-15',
    })

    const day = await mark(client, user, '2026-10-02', [
      { labour_id: a.id, present: true },
      { labour_id: b.id, present: true },
    ])
    assert.containsSubset(day.summary, { total: 2, present: 2, absent: 0 })
    assert.isTrue(day.items.find((i: any) => i.labour_id === a.id).present)
    assert.notInclude(
      day.items.map((i: any) => i.labour_id),
      late.id
    )

    // Absent removes the row; marking present twice keeps one row
    const absent = await mark(client, user, '2026-10-02', [{ labour_id: b.id, present: false }])
    assert.isFalse(absent.items.find((i: any) => i.labour_id === b.id).present)
    assert.containsSubset(absent.summary, { present: 1, absent: 1 })
    await mark(client, user, '2026-10-02', [{ labour_id: a.id, present: true }])
    const rows = await Attendance.query().where('date', '2026-10-02')
    assert.deepEqual(
      rows.map((r) => r.labourId),
      [a.id]
    )

    const notEmployed = await client
      .put(`${API}/attendance`)
      .loginAs(user)
      .json({ date: '2026-10-02', records: [{ labour_id: late.id, present: true }] })
    notEmployed.assertStatus(400)

    const future = await client
      .put(`${API}/attendance`)
      .loginAs(user)
      .json({ date: '2099-01-01', records: [] })
    future.assertStatus(422)

    const calendar = await client
      .get(`${API}/labours/${a.id}/attendance?month=2026-10`)
      .loginAs(user)
    assert.lengthOf(calendar.body().data.days, 31)
    assert.equal(calendar.body().data.summary.present, 1)
    assert.isTrue(calendar.body().data.days[1].present) // 2 Oct
    assert.isFalse(calendar.body().data.days[0].present)
  })

  test('attendance day: 20 a page, search, summary for the whole day', async ({
    client,
    assert,
  }) => {
    const user = await createUser()
    const ids: string[] = []
    for (let i = 1; i <= 25; i++) {
      const lb = await addLabour(client, user, {
        name: `Worker ${String(i).padStart(2, '0')}`,
        joining_date: '2026-10-01',
      })
      ids.push(lb.id)
    }
    // 3 present, one of them on page 2
    const saved = await mark(
      client,
      user,
      '2026-10-05',
      [
        { labour_id: ids[0], present: true },
        { labour_id: ids[1], present: true },
        { labour_id: ids[22], present: true },
      ],
      true
    )
    // PUT ?rows=saved answers with only the saved rows and the day's summary
    assert.lengthOf(saved.items, 3)
    assert.containsSubset(saved.summary, { total: 25, present: 3, absent: 22 })

    // Older apps (no page, no rows=saved) still get every labour
    const legacyPut = await mark(client, user, '2026-10-05', [{ labour_id: ids[3], present: true }])
    assert.lengthOf(legacyPut.items, 25)
    const legacyGet = (await client.get(`${API}/attendance?date=2026-10-05`).loginAs(user)).body()
      .data
    assert.lengthOf(legacyGet.items, 25)

    const get = async (q: string) =>
      (await client.get(`${API}/attendance?date=2026-10-05&${q}`).loginAs(user)).body().data
    const page1 = await get('page=1')
    assert.lengthOf(page1.items, 20)
    assert.containsSubset(page1, { page: 1, limit: 20, total: 25, last_page: 2 })
    assert.containsSubset(page1.summary, { total: 25, present: 4, absent: 21 })
    assert.equal(page1.items[0].name, 'Worker 01')
    const page2 = await get('page=2')
    assert.lengthOf(page2.items, 5)
    assert.isTrue(page2.items.find((i: any) => i.labour_id === ids[22]).present)

    const search = await get('search=Worker 2')
    assert.sameMembers(
      search.items.map((i: any) => i.name),
      ['Worker 20', 'Worker 21', 'Worker 22', 'Worker 23', 'Worker 24', 'Worker 25']
    )
    assert.equal(search.total, 6)
    assert.equal(search.summary.total, 25, 'summary ignores the search')
  })
})
