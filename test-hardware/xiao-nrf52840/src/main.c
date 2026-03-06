/*
 * BLE Smart Glasses Detector — XIAO nRF52840 test advertiser
 *
 * Cycles through the three target company IDs, advertising each for
 * ADV_HOLD_MS before switching to the next. Watch the USB serial console
 * (115200 baud) to see which ID is currently on-air.
 *
 * Prerequisites:
 *   - Zephyr SDK (https://docs.zephyrproject.org/latest/develop/getting_started/)
 *   - Board support for xiao_ble (included in Zephyr mainline)
 *
 * Build:
 *   west build -b xiao_ble/nrf52840/sense
 *
 * Flash:
 *   Double-press the reset button to enter UF2 bootloader and drag-drop
 *   build/zephyr/zephyr.uf2 onto the XIAO-SENSE drive.
 *   (cp /path/to/zephyr.uf2 /Volumes/XIAO-SENSE/ is more reliable than Finder)
 */

#include <zephyr/kernel.h>
#include <zephyr/bluetooth/bluetooth.h>
#include <zephyr/bluetooth/hci.h>
#include <zephyr/sys/printk.h>
#include <zephyr/drivers/gpio.h>
#include <string.h>

/* Each advertising slot lasts this long before switching to the next ID. */
#define ADV_HOLD_MS  5000
#define BLINK_MS     500

/* Green LED — blinks while advertising to indicate the app is running. */
static const struct gpio_dt_spec led = GPIO_DT_SPEC_GET(DT_ALIAS(led1), gpios);

/*
 * Company IDs in little-endian byte order, as they appear in the
 * Manufacturer Specific Data AD structure (type 0xFF).
 *
 *   0x01AB → { 0xAB, 0x01 }
 *   0x058E → { 0x8E, 0x05 }
 *   0x0D53 → { 0x53, 0x0D }
 */
static const struct {
    uint8_t data[2];
    const char *label;
    const char *name;
} company_ids[] = {
    { { 0xAB, 0x01 }, "0x01AB", "Test Device 1" },
    { { 0x8E, 0x05 }, "0x058E", "Test Device 2" },
    { { 0x53, 0x0D }, "0x0D53", "Test Device 3" },
};

#define N_IDS ARRAY_SIZE(company_ids)

/* Updated each cycle before calling bt_le_adv_start(). */
static uint8_t mfr_data[2];

/* Non-connectable advertising at ~100 ms interval. */
static const struct bt_le_adv_param adv_param =
    BT_LE_ADV_PARAM_INIT(0,
                         BT_GAP_ADV_FAST_INT_MIN_2,
                         BT_GAP_ADV_FAST_INT_MAX_2,
                         NULL);


int main(void)
{
    printk("BLE Smart Glasses Detector — XIAO nRF52840 test advertiser\n");

    gpio_pin_configure_dt(&led, GPIO_OUTPUT_INACTIVE);

    int err = bt_enable(NULL);
    if (err) {
        printk("bt_enable failed: %d\n", err);
        return err;
    }

    printk("Bluetooth ready — cycling through %d company IDs\n", (int)N_IDS);

    for (int idx = 0; ; idx = (idx + 1) % N_IDS) {
        mfr_data[0] = company_ids[idx].data[0];
        mfr_data[1] = company_ids[idx].data[1];

        struct bt_data ad[] = {
            BT_DATA_BYTES(BT_DATA_FLAGS, BT_LE_AD_GENERAL | BT_LE_AD_NO_BREDR),
            BT_DATA(BT_DATA_MANUFACTURER_DATA, mfr_data, sizeof(mfr_data)),
            BT_DATA(BT_DATA_NAME_COMPLETE,
                    company_ids[idx].name,
                    strlen(company_ids[idx].name)),
        };

        err = bt_le_adv_start(&adv_param, ad, ARRAY_SIZE(ad), NULL, 0);
        if (err) {
            printk("bt_le_adv_start failed: %d\n", err);
        } else {
            printk("Advertising company ID %s (%d ms)\n",
                   company_ids[idx].label, ADV_HOLD_MS);
        }

        for (int t = 0; t < ADV_HOLD_MS; t += BLINK_MS) {
            gpio_pin_toggle_dt(&led);
            k_msleep(BLINK_MS);
        }
        bt_le_adv_stop();
    }

    return 0;
}
