# Traceability & Coverage Matrix

Live overview of all registered gameplay requirements and their current verification depth.

## All Requirements

```{needtable}
:columns: id, title, map, priority, coverage, status
:style: table
:sort: id
```

## P0 Requirements Missing Real-Client WC3 3.0 E2E

```{needtable}
:filter: priority == "P0" and coverage != "e2e"
:columns: id, title, map, coverage, tests
:style: table
:sort: id
```

## Uncovered Requirements (`coverage == none`)

```{needtable}
:filter: coverage == "none"
:columns: id, title, map, priority
:style: table
:sort: id
```
