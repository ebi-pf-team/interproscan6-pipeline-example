# InterProScan 6 pipeline example

A minimal Nextflow pipeline that runs [InterProScan 6](https://github.com/ebi-pf-team/interproscan6) as part of a larger workflow and passes its results to a downstream step.

```
proteins.faa ──> PREPARE_INTERPROSCAN ──> INTERPROSCAN ──> SUMMARISE_DOMAINS
                                              │                  │
                                    proteins.faa.tsv     domain_architectures.tsv
                                    proteins.faa.json    signature_counts.tsv
```

Use it as a starting point for adding InterProScan to your own pipeline. For a step-by-step explanation, see [Integrating InterProScan into a Nextflow pipeline](https://interproscan6.readthedocs.io/en/latest/integrating/) in the InterProScan documentation.

## Requirements

- Nextflow 25.10.4 or later
- Docker, Podman, Singularity or Apptainer

## Quick start

```bash
git clone --recurse-submodules https://github.com/ebi-pf-team/interproscan6-pipeline-example.git
cd interproscan6-pipeline-example
nextflow run main.nf -profile docker
```

By default, the pipeline runs the COILS and MobiDB-lite analyses on the 103 proteins in `examples/proteins.faa`. These analyses need no data download, so the first run takes a few minutes. The results are written to `results/`:

| File                       | Created by          | Contents                                                     |
|----------------------------|---------------------|--------------------------------------------------------------|
| `proteins.faa.tsv`         | InterProScan        | InterProScan matches (TSV)                                   |
| `proteins.faa.json`        | InterProScan        | InterProScan matches (JSON)                                  |
| `domain_architectures.tsv` | `SUMMARISE_DOMAINS` | One row per protein, listing its matches in sequence order  |
| `signature_counts.tsv`     | `SUMMARISE_DOMAINS` | Number of proteins matched by each signature                |

To run other analyses or use your own sequences:

```bash
nextflow run main.nf -profile docker \
    --input my_proteins.faa \
    --applications pfam,smart,coils \
    --datadir /path/to/ips6-data
```

Analyses such as Pfam need data files. InterProScan downloads them into `--datadir` the first time they are used. See `nextflow.config` for all parameters.

## How it works

| Path                                        | Purpose                                                                                   |
|---------------------------------------------|-------------------------------------------------------------------------------------------|
| `subworkflows/interproscan6/`               | InterProScan, added as a Git submodule and pinned to a release                            |
| `main.nf`                                   | Calls `PREPARE_INTERPROSCAN` and `INTERPROSCAN`, then passes the TSV to the downstream step |
| `modules/summarise_domains/`                | The downstream step (replace this with your own processes)                                 |
| `bin/summarise_domains.py`                  | Script run by `SUMMARISE_DOMAINS`                                                          |
| `nextflow.config`                           | Parameters, and the InterProScan base config and container profiles                       |
| `lib/`, `assets/`, InterProScan's `bin/` scripts | Copied from the submodule (see below)                                                 |
| `scripts/sync-interproscan.sh`              | Copies InterProScan's `lib/`, `bin/` and `assets/` files from the submodule               |

Nextflow only uses the `lib/`, `bin/` and `assets/` directories of the pipeline that is launched, not those of included workflows. That's why InterProScan's files are copied into this repository.

## Updating InterProScan

```bash
cd subworkflows/interproscan6
git fetch --tags
git checkout <new-version>
cd ../..
./scripts/sync-interproscan.sh
```

Then:

1. Set `interproscanVersion` in `nextflow.config` to the new version.
2. Check the `take:` block of `subworkflows/interproscan6/workflows/interproscan.nf`. The arguments of `INTERPROSCAN` are positional and can change between releases, so update the call in `main.nf` to match.
3. Commit the submodule and the copied files: `git add subworkflows/interproscan6 lib bin assets nextflow.config main.nf`.

> [!NOTE]
> `scripts/sync-interproscan.sh` currently applies a one-line fix to the copied `lib/` for a bug in InterProScan 6.0.3.0 (`PREPARE_INTERPROSCAN` fails with `Missing process or function toURI()`). Remove that step once the fix is in an InterProScan release.

## Continuous integration

GitHub Actions runs the example on every push and pull request. Every Monday, it also runs the example against InterProScan's `main` branch, so a change in InterProScan that would break pipelines like this one is caught before it is released.
