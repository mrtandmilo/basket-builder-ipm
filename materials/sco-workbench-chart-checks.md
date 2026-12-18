# SCO Workbench dashboard reproduction notes

Tested 18 December 2026 with Node 24.19.0 and SCO Workbench revision [2e003fb](https://github.com/intersystems-community/sco-workbench/tree/2e003fbb2f98327d1b5c00f7d922e74fb4e9c4a8). The examples exercise the same ECharts builder used by the dashboard routes. The fixtures are synthetic warehouse values. Neither example requires a database.

From a checkout of that revision, run the following from its root with Node 24. Type removal uses Node's built-in TypeScript support and preserves the renderer logic.

```sh
t=$(mktemp -d)
node --input-type=module - "$t" <<'JS'
import fs from 'node:fs';
import {stripTypeScriptTypes} from 'node:module';
const dir = process.argv[2];
for (const name of ['chart-plan', 'echarts-spec-builder']) {
  const ts = fs.readFileSync('backend/src/dashboard/' + name + '.ts', 'utf8');
  fs.writeFileSync(dir + '/' + name + '.js', stripTypeScriptTypes(ts));
}
fs.writeFileSync(dir + '/package.json', '{"type":"module"}');
JS
cd "$t"
```

## Diverging Bar drops a series

```sh
node --input-type=module <<'JS'
import {capabilityFor} from './chart-plan.js';
import {echartsBuilder} from './echarts-spec-builder.js';
const data = {
  categories: ['North', 'South', 'West'],
  series: [{name: 'Monday', data: [4,6,9]}, {name: 'Tuesday', data: [-3,-8,2]}],
  meta: {dimensionKind: 'categorical', shown: 3, total: 3, truncated: false}
};
for (const type of ['bar', 'divergingBar']) {
  const spec = echartsBuilder.build(data, type);
  console.log(type, capabilityFor(data).includes(type), spec.series.map(s => s.data));
}
JS
```

Both chart types are offered. Bar emits two series. Diverging Bar emits only 4, 6 and 9. The negative warehouse changes disappear. The output was the same on two runs. The offered chart should retain both series or restrict this chart type to supported inputs.

## Column chart omits the ranking disclosure

```sh
node --input-type=module <<'JS'
import {plan} from './chart-plan.js';
import {echartsBuilder} from './echarts-spec-builder.js';
const data = {
  categories: ['North', 'South'],
  series: [{name: 'Orders', data: [42,37]}],
  meta: {dimensionKind: 'categorical', shown: 2, total: 5, truncated: true,
         valueLabel: 'Orders', categoryLabel: 'Warehouse'}
};
const spec = echartsBuilder.build(data, 'column');
console.log(plan(data,'column').subtitle, spec.title);
console.log(JSON.stringify(spec).includes('Showing top 2 of 5'));
JS
```

The plan emits “Showing top 2 of 5”. The delivered specification contains only the title “Orders by Warehouse”, and the text check returns false on both runs. An 800 × 450 SVG render with ECharts 6.1.0 also displayed the title without the disclosure. The column chart should show that the ranking covers two of five warehouses.
