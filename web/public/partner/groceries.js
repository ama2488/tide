// The app's "this week" list (GroceryPlan.make), for the next seven days.
import { dayNumber, dayString } from './cycle.js';

const WEEK = ['produce', 'meatAndFish', 'dairyAndEggs'];

export function weekList(cycle, day, content) {
  const kept = new Map();
  for (let i = 0; i < 7; i++) {
    const n = cycle.cycleDay(dayString(dayNumber(day) + i));
    for (const item of content.groceries[cycle.window(n)]) {
      if (WEEK.includes(item.aisle) && !kept.has(item.name)) kept.set(item.name, item);
    }
  }
  return WEEK.map(id => ({
    aisle: content.aisles[id],
    items: [...kept.values()].filter(i => i.aisle === id).map(({ name, why }) => ({ name, why })),
  })).filter(g => g.items.length);
}
