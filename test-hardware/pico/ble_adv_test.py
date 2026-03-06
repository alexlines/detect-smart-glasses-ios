import bluetooth
import struct

# broadcast company id's via BLE advertisement payload using a raspberry pi pico 2
# Flash MicroPython onto the pico (if not there already, grab the .uf2 from micropython.org), then drop this file on it using Thonny etc

# Build a minimal BLE advertisement payload
# AD structure: [length, type, ...data]
# 02 01 06  = Flags (LE General Discoverable, BR/EDR not supported)
# 03 FF XX YY = Manufacturer Specific Data (type 0xFF), company ID little-endian

def make_adv_payload(company_id: int, name: str | None = None) -> bytes:
    lsb = company_id & 0xFF
    msb = (company_id >> 8) & 0xFF

    payload = (
        b'\x02\x01\x06'           # Flags
        + bytes([3, 0xFF, lsb, msb])  # Manufacturer specific data
    )
    if name:
        encoded = name.encode()
        payload += bytes([len(encoded) + 1, 0x09]) + encoded  # Complete local name
    return payload

ble = bluetooth.BLE()
ble.active(True)

COMPANY_ID = 0x01AB  # swap to 0x058E or 0x0D53 to test the others
payload = make_adv_payload(COMPANY_ID, name="PicoTest")

# Advertise every 100 ms, non-connectable
ble.gap_advertise(100_000, adv_data=payload, connectable=False)
print(f"Advertising company ID 0x{COMPANY_ID:04X} — bring your iPhone close")

# To stop advertising, just unplug it or open a REPL and run bluetooth.BLE().gap_advertise(None).
