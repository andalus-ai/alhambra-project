# M41 — Project Schedule calculation engine

## Purpose

Add deterministic critical-path calculations to the framework-neutral Project
schedule domain. The calculation is a pure function of a validated schedule,
a project start date, and an explicit duration for every task.

## Calculation model

- Forward pass calculates earliest start/finish.
- Backward pass calculates latest start/finish.
- Total float and free float are reported in elapsed calendar days.
- Zero total float marks a critical task; a deterministic critical path is
  returned when critical dependency edges form a path.
- Supports finish-to-start, start-to-start, finish-to-finish, and
  start-to-finish dependencies with positive lag and negative lead.
- Existing task start dates are earliest-start floors; existing end dates are
  finish deadlines. Impossible deadlines remain visible as negative float.
- Every task requires an explicit non-negative duration. Zero is valid for
  milestones. Missing or extraneous duration keys are rejected.

## Date and duration semantics

Duration is elapsed calendar days, not inclusive day count. A one-day task
starting on 2027-01-01 finishes on 2027-01-02. No business-day assumptions,
holidays, work shifts, time zones, resource leveling, or automatic duration
inference are applied. Dates are civil dates and calculation output remains
within the ProjectCalendarDate supported range.

## Boundaries

This engine does not mutate the schedule, persist calculations, choose a
calendar, allocate resources, or render Gantt UI. Construction, commerce,
PSA, and other products can supply their own duration and calendar policies
outside this core engine.
