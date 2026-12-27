#include <stdio.h>
#include "pico/stdlib.h"
#include "hardware/spi.h"

#define PIN_MOSI 16
#define PIN_CS 17
#define PIN_SCK 18
#define PIN_MISO 19
#define PIN_INT 20
#define PIN_USB_PWR 21

uint16_t read_switches()
{
    uint16_t val = 0;
    for (int i = 0; i < 16; i++) {
        if (gpio_get(i) == 0) {
            val = val | (1 << i);
        }
    }
    return val;
}

void start_spi()
{
    spi_init(spi0, 1000000);
    spi_set_slave(spi0, true);
    spi_set_format(spi0, 8, SPI_CPOL_1, SPI_CPHA_1, SPI_MSB_FIRST);
}

int main()
{
    uint16_t sw = 0;
    uint16_t last = 0;
    uint16_t now = 0;
    int same = 0;

    stdio_init_all();

    for (int i = 0; i < 16; i++) {
        gpio_init(i);
        gpio_set_dir(i, GPIO_IN);
        gpio_pull_up(i);
    }

    gpio_init(PIN_USB_PWR);
    gpio_put(PIN_USB_PWR, 0);
    gpio_set_dir(PIN_USB_PWR, GPIO_OUT);

    gpio_init(PIN_INT);
    gpio_put(PIN_INT, 1);
    gpio_set_dir(PIN_INT, GPIO_OUT);

    start_spi();
    gpio_set_function(PIN_MOSI, GPIO_FUNC_SPI);
    gpio_set_function(PIN_CS, GPIO_FUNC_SPI);
    gpio_set_function(PIN_SCK, GPIO_FUNC_SPI);
    gpio_set_function(PIN_MISO, GPIO_FUNC_SPI);
    gpio_pull_up(PIN_CS);
    gpio_pull_up(PIN_SCK);

    sleep_ms(10);
    sw = read_switches();
    last = sw;

    while (1) {
        now = read_switches();
        if (now == last) {
            if (same < 10) {
                same++;
            }
        } else {
            same = 0;
            last = now;
        }
        if (same == 10 && now != sw) {
            sw = now;
            printf("switches: %04X\n", sw);
        }

        uint8_t hi = sw >> 8;
        uint8_t lo = sw & 0xFF;
        uint8_t check = hi ^ lo ^ 0x5A;

        start_spi();
        spi_get_hw(spi0)->dr = 0xA5;
        spi_get_hw(spi0)->dr = hi;
        spi_get_hw(spi0)->dr = lo;
        spi_get_hw(spi0)->dr = check;

        gpio_put(PIN_INT, 0);

        int count = 0;
        uint32_t start = time_us_32();
        while (count < 4 && time_us_32() - start < 20000) {
            if (spi_is_readable(spi0)) {
                uint8_t trash = spi_get_hw(spi0)->dr;
                (void)trash;
                count++;
            }
        }

        gpio_put(PIN_INT, 1);
        sleep_us(10);
    }
}
