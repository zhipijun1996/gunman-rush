// Exercise the embedded script against the rendered controls without launching a browser.
const assert = require('node:assert/strict');
const {readFileSync} = require('node:fs');
const {runInNewContext} = require('node:vm');
const html = readFileSync(process.argv[2], 'utf8');
const matches = expr => Array.from(html.matchAll(expr), m => m[1]);
const controls = new Map();
const node = (dataset = {}, attrs = {}) => ({
  dataset, attrs, style: {}, hidden: false,
  clientHeight: 360, clientWidth: 360, scrollLeft: 0, scrollTop: 0,
  getBoundingClientRect: () => ({x: 0, y: 0, top: 0, width: 360, height: 360}),
  classList: {toggle(key, on) { this[key] = on; }},
  setAttribute(key, value) { attrs[key] = value; },
  getAttribute: key => attrs[key],
  removeAttribute(key) { delete attrs[key]; },
  matches: selector => selector === 'details' && (attrs.id.startsWith('facts-') || attrs.id === 'checks'),
  scrollIntoView() {}, focus() {},
});
const link = id => ({...node({}, {href: '#' + id, 'aria-label': id}), hash: '#' + id});
for (const id of matches(/ id="([^"]+)"/g)) controls.set(id, node({}, {id}));
const byId = id => controls.get(id);
const svg = node();
byId('viewport').querySelector = () => svg;
const options = Array.from(html.matchAll(/<option value="([^"]+)" data-ids="([^"]+)"/g),
  ([, value, ids]) => ({value, dataset: {ids}}));
const menus = ['map','rooms'].map(id => ({...node(), options, closest: () => byId(id)}));
const shapes = matches(/<a href="#(P\d+)" class="shape"/g).map(link);
const index = matches(/<a href="#(P\d+)" style="--tone:[^"]+" aria-label=/g).map(link);
const keys = matches(/<button data-key="([^"]+)"/g).map(key => node({key}));
const edges = matches(/<g data-edge="([^"]+)"/g).map(edge => node({edge}));
const links = matches(/data-trip="([^"]+)"/g).map(trip => node({trip}));
const steps = [];
const routes = Array.from(html.matchAll(/<div data-route="([^"]+)" data-edges="([^"]+)" hidden>([\s\S]*?)<\/div>/g),
  ([, route, edges, body]) => {
    const parent = node({route, edges});
    for (const [, stop] of body.matchAll(/data-stop="(P\d+)"/g))
      steps.push({...node({stop}), closest: () => parent});
    return parent;
  });
const selectors = {'select[data-filter]': menus, '[data-key]': keys, '.shape': shapes, '.index a': index,
  '[data-route]': routes, '[data-trip]': links, '[data-edge]': edges, '[data-stop]': steps, 'nav a': []};
const location = {hash: '#P11'};
const listeners = [];
const context = {
  document: {getElementById: byId, querySelectorAll: selector => selectors[selector]},
  location, history: {replaceState(_, __, hash) { location.hash = hash; }},
  window: {addEventListener(event, f) { if (event === 'hashchange') listeners.push(f); }},
};
function go(id) {
  location.hash = '#' + id;
  listeners.forEach(fn => fn());
}
function expectRoom(id) {
  assert.deepEqual(index.filter(a => !byId(a.hash.slice(1)).hidden).map(a => a.hash), ['#' + id]);
  for (const group of [shapes, index])
    assert.deepEqual(group.filter(a => a.attrs['aria-current']).map(a => a.hash), ['#' + id]);
  assert.equal(byId('read-stop').href, '#' + id);
}
runInNewContext(html.match(/<script>([\s\S]*?)<\/script>/)[1], context);
expectRoom('P11');
for (const room of index) {
  go(room.hash.slice(1));
  expectRoom(room.hash.slice(1));
}
for (const k of keys) {
  k.onclick();
  assert(menus.every(m => m.value === k.dataset.key));
  const expected = options.find(o => o.value === k.dataset.key).dataset.ids;
  for (const group of [shapes.filter(a => !a.classList.muted), index.filter(a => !a.hidden)])
    assert.equal(group.map(a => a.hash.slice(1)).join(' '), expected);
}
assert(routes.length && steps.length);
for (const route of routes) {
  links.find(a => a.dataset.trip === route.dataset.route).onclick();
  assert.equal(route.hidden, false);
  assert.equal(byId('itinerary').hidden, false);
  const crossed = edges.filter(e => e.classList.crossed).map(e => e.dataset.edge);
  assert.deepEqual(new Set(crossed), new Set(route.dataset.edges.split(' ')));
  for (const step of steps.filter(s => s.closest() === route)) {
    step.onclick();
    expectRoom(step.dataset.stop);
    assert.deepEqual(steps.filter(s => s.attrs['aria-current']), [step]);
  }
}
menus[1].value = 'all';
menus[1].onchange();
assert.equal(byId('itinerary').hidden, true);
assert(!edges.some(e => e.classList.crossed));
for (let n = 0; n < 3; n++) byId('plus').onclick();
assert(byId('plus').disabled);
byId('minus').onclick();
byId('fit').onclick();
assert.equal(svg.style.width, '100%');
assert(byId('minus').disabled);
go("facts-P11");
expectRoom("P11");
assert(byId("facts-P11").open);
go("checks");
assert(byId("checks").open);
const jump = byId("jump");
jump.value = routes.at(-1).dataset.route;
jump.onchange();
assert.equal(location.hash, "#" + routes.at(-1).dataset.route);
assert.equal(jump.value, "");
console.log('Node · room selection, type filters, ' + routes.length + ' routes, ' + steps.length +
            ' internal stops, zoom/reset, jump menu and fact links OK');
