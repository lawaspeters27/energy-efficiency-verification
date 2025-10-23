# Energy Efficiency Verification

A Clarity smart contract for managing Measurement & Verification (M&V) workflows in energy efficiency projects.

Clients hire certified verifiers to measure energy savings from efficiency upgrades. The contract enforces industry-standard M&V protocol: establish baseline → start monitoring → collect readings → calculate savings.

## Baseline Establishment

Verifiers record pre-upgrade consumption patterns over a defined measurement period. Baseline data anchors all future savings calculations. Projects can't begin monitoring until baselines are locked in.

## Continuous Monitoring

Post-upgrade consumption readings are recorded periodically using composite keys (project + period). This structure supports flexible reporting intervals - monthly, quarterly, annual - without restructuring data.

## Savings Verification

Verifiers submit savings reports with both absolute values and percentage reductions. Owner-controlled verification adds third-party validation layer for regulatory compliance or incentive programs. Unverified reports still provide operational metrics while verified reports unlock financial benefits.

The permission model separates concerns: clients control project initiation, verifiers handle technical measurements, and the contract owner provides independent validation.
