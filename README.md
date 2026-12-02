# InterProScan 6 pipeline examples

Two minimal Nextflow pipelines that run [InterProScan 6](https://github.com/ebi-pf-team/interproscan6) as part of a larger workflow and pass its results to a downstream step. They show the two ways to add InterProScan to your own pipeline. Each example is a complete pipeline in its own directory, so you can copy either one as a starting point.

| Example | How InterProScan is run | Use it when |
|---|---|---|
| [`example_1/`](example_1/): include InterProScan's workflows | InterProScan's workflows run as part of your pipeline | You want a single pipeline run, with shared resume, scheduling and reporting |
| [`example_2/`](example_2/): call `nextflow run` from a process | A process runs InterProScan as a separate Nextflow pipeline | You want the quickest set-up and don't mind InterProScan running as a black box |

Each example's README explains how to run it and how to build it yourself, step by step.

Both examples run the same downstream step, `SUMMARISE_DOMAINS`, and write the same files to `results/` inside the example directory:

| File                       | Created by          | Contents                                                    |
|----------------------------|---------------------|-------------------------------------------------------------|
| `proteins.faa.tsv`         | InterProScan        | InterProScan matches (TSV)                                  |
| `proteins.faa.json`        | InterProScan        | InterProScan matches (JSON)                                 |
| `domain_architectures.tsv` | `SUMMARISE_DOMAINS` | One row per protein, listing its matches in sequence order |
| `signature_counts.tsv`     | `SUMMARISE_DOMAINS` | Number of proteins matched by each signature               |

For more detail, see [Integrating InterProScan into a Nextflow pipeline](https://interproscan6.readthedocs.io/en/latest/integrating/) in the InterProScan documentation.

## Requirements

- Nextflow 25.10.4 or later
- Docker, Podman, Singularity or Apptainer
- Git, to clone this repository and (for Example 1) its submodule

## Quick start

```bash
git clone --recurse-submodules https://github.com/ebi-pf-team/interproscan6-pipeline-example.git
cd interproscan6-pipeline-example

# Example 1: include InterProScan's workflows
cd example_1
nextflow run . -profile docker
cd ..

# Example 2: call `nextflow run` from a process
cd example_2
nextflow run . -profile docker
```

By default, both examples run the COILS and MobiDB-lite analyses on 103 proteins (`proteins.faa`). These analyses need no data download, so each run takes a few minutes.

## Repository layout

```
.
├── example_1/                        # include InterProScan's workflows
│   ├── main.nf
│   ├── nextflow.config
│   ├── subworkflows/interproscan6/   # InterProScan, as a Git submodule pinned to a release
│   ├── lib/  bin/  assets/           # copied from the submodule by scripts/sync-interproscan.sh
│   ├── scripts/sync-interproscan.sh
│   ├── modules/summarise_domains/    # downstream step
│   └── proteins.faa                  # example input
└── example_2/                        # call `nextflow run` from a process
    ├── main.nf
    ├── nextflow.config
    ├── modules/summarise_domains/    # downstream step (same as in example_1)
    └── proteins.faa                  # example input
```

## Continuous integration

GitHub Actions runs both examples on every push and pull request. Every Monday, it also runs Example 1 against InterProScan's `main` branch, so a change in InterProScan that would break pipelines like this one is caught before it is released.
