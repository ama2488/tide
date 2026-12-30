// The app's "this week" list (GroceryPlan.make), for the next seven days.
import { dayNumber, dayString } from './cycle.js';

const WEEK = ['produce', 'meatAndFish', 'dairyAndEggs'];

/** What tonight's dinner needs, dish by dish. Nobody plans one while a period is late. */
export function dinnerList(cycle, day, content) {
  return cycle.isLate(day) ? [] : content.moments[cycle.moment(cycle.cycleDay(day))].dinner;
}

/** Whether tonight's dinner already has this, so the list doesn't say it twice. */
function covered(name, dinner) {
  const parts = name.split(/ or | & |, /);
  return dinner.some(d => d.items.some(i => parts.some(p => i.includes(p) || p.includes(i))));
}

export function weekList(cycle, day, content, dinner = []) {
  const kept = new Map();
  for (let i = 0; i < 7; i++) {
    const date = dayString(dayNumber(day) + i);
    // while a period is late, the days ahead stay late luteal instead of starting a cycle that hasn't
    const n = cycle.isLate(day) ? cycle.cycle : cycle.cycleDay(date);
    for (const item of content.groceries[cycle.window(n)]) {
      if (WEEK.includes(item.aisle) && !kept.has(item.name) && !covered(item.name, dinner)) kept.set(item.name, item);
    }
  }
  return WEEK.map(id => ({
    aisle: content.aisles[id],
    items: [...kept.values()].filter(i => i.aisle === id).map(({ name, why }) => ({ name, why })),
  })).filter(g => g.items.length);
}
