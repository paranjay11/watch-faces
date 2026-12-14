// Smoke-test the watchface build lifecycle without requiring a physical watch.
const fs = require('node:fs')
const path = require('node:path')
const vm = require('node:vm')
const assert = require('node:assert/strict')

const source = fs.readFileSync(
  path.join(__dirname, '..', 'satisfy-face', 'watchface', 'index.js'),
  'utf8'
)

function runFace(failClock) {
  const widgets = []
  const values = {
    BATTERY: { current: 78 },
    DISTANCE: { current: 15500 },
    HEART: { current: 96, last: 95 },
    STRESS: { current: 12 },
    CALORIE: { current: 616 },
    TIME: { week: 1, month: 6, day: 30 },
  }

  const hmUI = {
    widget: { IMG: 'IMG', IMG_POINTER: 'IMG_POINTER', TEXT_IMG: 'TEXT_IMG', IMG_TIME: 'IMG_TIME' },
    align: { LEFT: 1, RIGHT: 2 },
    data_type: { BATTERY: 'BATTERY', WEATHER_CURRENT: 'WEATHER_CURRENT' },
    prop: { TEXT: 'TEXT', SRC: 'SRC' },
    createWidget(type, options) {
      if (failClock && type === 'IMG_TIME') throw new Error('simulated IMG_TIME failure')
      const widget = {
        type,
        options,
        properties: {},
        setProperty(name, value) { this.properties[name] = value },
      }
      widgets.push(widget)
      return widget
    },
  }

  const hmSensor = {
    id: Object.fromEntries(Object.keys(values).map((key) => [key, key])),
    event: { MINUTEUNIT: 'MINUTEUNIT', CHANGE: 'CHANGE', LAST: 'LAST', CURRENT: 'CURRENT' },
    createSensor(id) {
      return Object.assign({
        addEventListener() {},
        removeEventListener() {},
      }, values[id])
    },
  }

  const context = {
    hmUI,
    hmSensor,
    console: { log() {} },
    WatchFace(definition) { definition.build() },
  }

  vm.runInNewContext(source, context, { filename: 'watchface/index.js' })
  return widgets
}

const normal = runFace(false)
assert.equal(normal[0].type, 'IMG', 'background must be created first')
assert.equal(normal[0].options.src, 'bg.png')
const clock = normal.find((widget) => widget.type === 'IMG_TIME')
assert.ok(clock, 'clock must be created')
assert.equal(clock.options.hour_array.length, 10)
assert.equal(clock.options.minute_array.length, 10, 'minutes need an explicit digit array')
for (const widget of normal.filter((item) => item.type === 'TEXT_IMG')) {
  assert.equal(widget.options.dot_image, 'digitdot.png')
}
const day = normal.find((widget) => widget.type === 'TEXT_IMG' && widget.options.x === 111 && widget.options.y === 88)
const month = normal.find((widget) => widget.type === 'TEXT_IMG' && widget.options.x === 159 && widget.options.y === 88)
assert.equal(day.properties.TEXT, '30', 'day must precede month, matching SUN.30.06')
assert.equal(month.properties.TEXT, '06')
const needle = normal.find((widget) => widget.type === 'IMG_POINTER')
assert.equal(needle.options.x, 0)
assert.equal(needle.options.y, 0)
assert.equal(needle.options.center_x, 180)
assert.equal(needle.options.center_y, 234)

const withClockFailure = runFace(true)
assert.ok(withClockFailure.some((widget) => widget.type === 'IMG'))
assert.ok(withClockFailure.some((widget) => widget.type === 'TEXT_IMG'))

console.log(`PASS: ${normal.length} widgets; clock failure leaves ${withClockFailure.length} other widgets`)
