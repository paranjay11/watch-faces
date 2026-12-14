/**
 * CHANNEL TEST face — stock template, zero custom assets.
 * Renders a white rect + system-font text. No PNGs, no fonts, no sensors.
 * If this renders on the watch, the preview channel works and the problem
 * is in the Satisfy package (prime suspect: PNG->TGA asset conversion).
 * If this is also black, the channel itself is broken.
 */
WatchFace({
  onInit() {
    console.log('STOCK-TEST onInit')
  },

  build() {
    console.log('STOCK-TEST build start')
    hmUI.createWidget(hmUI.widget.FILL_RECT, {
      x: 30, y: 30, w: 300, h: 300, color: 0xffffff,
    })
    hmUI.createWidget(hmUI.widget.TEXT, {
      x: 40, y: 150, w: 280, h: 60,
      color: 0x000000, text: 'CHANNEL TEST OK', text_size: 32,
    })
    console.log('STOCK-TEST build end')
  },

  onDestroy() {},
})
