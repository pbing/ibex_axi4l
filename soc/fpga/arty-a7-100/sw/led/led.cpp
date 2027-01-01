// Blinky

#include <cstdint>

constexpr unsigned long long CLK_FIXED_FREQ_HZ = 25000000ULL;
constexpr unsigned int TICK_TIME = 10;    // 10 ms
constexpr unsigned int BLINK_TIME = 1000; // 1000 ms

static auto& SW        = *reinterpret_cast<volatile uint32_t*>(0x10000000);
static auto& LEDRGB    = *reinterpret_cast<volatile uint32_t*>(0x10001000);
static auto& LED       = *reinterpret_cast<volatile uint32_t*>(0x10002000);
static auto& BTN       = *reinterpret_cast<volatile uint32_t*>(0x10003000);
static auto& MTIME     = *reinterpret_cast<volatile uint32_t*>(0x10004000);
static auto& MTIMEH    = *reinterpret_cast<volatile uint32_t*>(0x10004004);
static auto& MTIMECMP  = *reinterpret_cast<volatile uint32_t*>(0x10004008);
static auto& MTIMECMPH = *reinterpret_cast<volatile uint32_t*>(0x1000400c);

extern "C" {
  __attribute__((interrupt)) void timer_interrupt_handler(void) {
    // sense buttons and switch RGB LEDs with color encoded in SW[2:0]
    if (!(SW & 0b1000)) {
      auto button = BTN;
      auto color = SW & 0b0111;
      uint32_t ledrgb_reg = 0;
      if (button & 0b0001) ledrgb_reg |= color;
      if (button & 0b0010) ledrgb_reg |= color << 3;
      if (button & 0b0100) ledrgb_reg |= color << 6;
      if (button & 0b1000) ledrgb_reg |= color << 9;
      LEDRGB = ledrgb_reg;
    }

    // blink every second green LEDs
    static unsigned int ticks = 0;
    if (++ticks == BLINK_TIME / TICK_TIME) {
      ticks = 0;
      LED += 1;
    }

    // increment mtimecmp
    auto mtimecmp = static_cast<uint64_t>(MTIMECMP);
    mtimecmp += CLK_FIXED_FREQ_HZ * TICK_TIME / 1000;
    MTIMECMP = 0xffffffff;
    MTIMECMPH = mtimecmp >> 32;
    MTIMECMP = mtimecmp & 0xffffffff;
  };
}

int main(void) {

#if DEBUG
  asm("csrci 0x7c0, 0"); // disable icache
#else
  asm("csrsi 0x7c0, 1"); // enable icache
#endif

  LEDRGB = 0;
  LED = 0;

  // get the current time
  uint32_t mtimeh, mtimel;
  do {
    mtimeh = MTIMEH;
    mtimel = MTIME;
  } while (MTIMEH != mtimeh);
  uint64_t mtime = mtimeh * 0x100000000UL + mtimel;

  // advance MTIMECMPH/MTIMECMP to the next tick
  uint64_t mtimecmp = mtime + (CLK_FIXED_FREQ_HZ * TICK_TIME / 1000);
  MTIMECMP = 0xffffffff;
  MTIMECMPH = mtimecmp >> 32;
  MTIMECMP = mtimecmp & 0xffffffff;

  asm("csrw mie, %0" : : "r"(1ul << 7)); // MTIE: Machine Timer Interrupt Enable
  asm("csrsi mnstatus, 1 << 3");         // NMIE: NMI Enable
  asm("csrsi mstatus, 1 << 3");          // MIE: Machine Interrupt Enable

  for (;;) {
    asm volatile("wfi");
  }
}
