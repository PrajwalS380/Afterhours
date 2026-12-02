// World price table (SYS-W10 AC3). Data, versioned: bump `version` on every change; the server logs which version is
// live (world_prices_set). A TypeScript data file because the server is one compiled JS file (D-151). Fictional names.
function wldPriceTable(): { version: number; items: { [id: string]: { category: string; price: number; stack: boolean } } } {
  return {
    version: 1,
    items: {
      ammo_box: { category: "ammo", price: 60, stack: true },
      medkit: { category: "meds", price: 120, stack: true },
      bandage: { category: "meds", price: 40, stack: true },
      cache_key: { category: "tools", price: 900, stack: false },
      lockpick_set: { category: "tools", price: 450, stack: false },
      pistol_kestrel: { category: "gear", price: 1800, stack: false },
      smg_harrier: { category: "gear", price: 4200, stack: false },
      vest_light: { category: "gear", price: 1500, stack: false },
      tyre_set: { category: "vehicle_parts", price: 700, stack: true },
      engine_tune: { category: "vehicle_parts", price: 2500, stack: false },
      hq_lockers: { category: "hq_upgrade", price: 6000, stack: false },
      hq_radio: { category: "hq_upgrade", price: 9000, stack: false },
    },
  };
}
