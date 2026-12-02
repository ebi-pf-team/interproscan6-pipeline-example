# InterProScan 6 pipeline examples

Two minimal Nextflow pipelines that run [InterProScan 6](https://github.com/ebi-pf-team/interproscan6) as part of a larger workflow and pass its results to a downstream step. They show the two ways to add InterProScan to your own pipeline:

| Example | How InterProScan is run | Use it when |
|---|---|---|
| [Include InterProScan's workflows](#example-1-include-interproscans-workflows) (`main.nf`) | InterProScan's workflows run as part of your pipeline | You want one pipeline run, with shared resume, scheduling and reporting |
| [Call `nextflow run`](#example-2-call-nextflow-run-from-a-process) (`nextflow-run/`) | A process runs InterProScan as a separate Nextflow pipeline | You want the quickest set-up and don't mind InterProScan running as a black box |

Both examples run the same downstream step, `SUMMARISE_DOMAINS`, and write the same files to `results/`:

| File                       | Created by          | Contents                                                    |
|----------------------------|---------------------|-------------------------------------------------------------|
| `proteins.faa.tsv`         | InterProScan        | InterProScan matches (TSV)                                  |
| `proteins.faa.json`        | InterProScan        | InterProScan matches (JSON)                                 |
| `domain_architectures.tsv` | `SUMMARISE_DOMAINS` | One row per protein, listing its matches in sequence order |
| `signature_counts.tsv`     | `SUMMARISE_DOMAINS` | Number of proteins matched by each signature               |

For a step-by-step explanation, see [Integrating InterProScan into a Nextflow pipeline](https://interproscan6.readthedocs.io/en/latest/integrating/) in the InterProScan documentation.

## Requirements

- Nextflow 25.10.4 or later
- Docker, Podman, Singularity or Apptainer

## Repository layout

```
.
├── main.nf                       # Example 1: includes InterProScan's workflows
├── nextflow.config               # Example 1: parameters and InterProScan config
├── subworkflows/interproscan6/   # Example 1: InterProScan, as a Git submodule pinned to a release
├── lib/  bin/  assets/           # Example 1: copied from the submodule by scripts/sync-interproscan.sh
├── scripts/sync-interproscan.sh
├── nextflow-run/
│   ├── main.nf                   # Example 2: runs InterProScan with `nextflow run`
│   └── nextflow.config           # Example 2: parameters
├── modules/summarise_domains/    # Downstream step, shared by both examples
└── examples/proteins.faa         # Example input: 103 proteins
```

By default, both examples run the COILS and MobiDB-lite analyses on `examples/proteins.faa`. These analyses need no data download, so the first run takes a few minutes.

## Example 1: include InterProScan's workflows

```
proteins.faa ──> PREPARE_INTERPROSCAN ──> INTERPROSCAN ──> SUMMARISE_DOMAINS
```

```bash
git clone --recurse-submodules https://github.com/ebi-pf-team/interproscan6-pipeline-example.git
cd interproscan6-pipeline-example
nextflow run main.nf -profile docker
```

To run other analyses or use your own sequences:

```bash
nextflow run main.nf -profile docker \
    --input my_proteins.faa \
    --applications pfam,smart,coils \
    --datadir /path/to/ips6-data
```

Analyses such as Pfam need data files. InterProScan downloads them into `--datadir` the first time they are used. See `nextflow.config` for all parameters.

### How it works

- InterProScan is added as a Git submodule in `subworkflows/interproscan6`, pinned to a release.
- `main.nf` includes `PREPARE_INTERPROSCAN` and `INTERPROSCAN`, then passes the TSV to the downstream step.
- `nextflow.config` includes InterProScan's base config (resource labels) and container profiles.
- Nextflow only uses the `lib/`, `bin/` and `assets/` directories of the pipeline that is launched, not those of included workflows. That's why `scripts/sync-interproscan.sh` copies InterProScan's files into this repository.

### Updating InterProScan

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

## Example 2: call `nextflow run` from a process

```
proteins.faa ──> RUN_INTERPROSCAN (nextflow run ebi-pf-team/interproscan6) ──> SUMMARISE_DOMAINS
```

```bash
git clone https://github.com/ebi-pf-team/interproscan6-pipeline-example.git
cd interproscan6-pipeline-example/nextflow-run
nextflow run . -profile docker
```

This example doesn't need the submodule or the copied files. To run a different InterProScan release, change `--interproscanVersion`.

### How it works

`RUN_INTERPROSCAN` runs this command, and declares InterProScan's output files as its outputs so the next step can use them:

```bash
nextflow run ebi-pf-team/interproscan6 -r 6.0.3.0 -profile docker \
    --input proteins.faa --outdir results --applications coils,mobidblite ...
```

Things to know about this approach:

- **Nextflow and Java must be on the host.** `RUN_INTERPROSCAN` has no container: it starts the inner Nextflow run, and the inner run starts InterProScan's containers. Set `--nextflowBin` if `nextflow` isn't on the `PATH`.
- **On a cluster, keep `RUN_INTERPROSCAN` on the local executor** (it is set to `executor 'local'`). It only supervises the inner run, which submits InterProScan's jobs itself. To submit those jobs to a scheduler, set `--interproscanProfile` to, for example, `slurm,singularity`.
- **Resume works per process, not per InterProScan task.** If the inner run fails partway through, `-resume` on the outer pipeline reruns InterProScan from the start.
- **InterProScan's tasks are hidden from the outer pipeline.** They don't appear in its reports, timeline or trace. The inner run's log is in the `RUN_INTERPROSCAN` task directory (`.command.log`).
- **Use an absolute `--datadir`**, shared between runs, so that InterProScan's data is only downloaded once. The example converts the path to an absolute one for you.
- The inner command sets `NXF_SYNTAX_PARSER=v2`, which InterProScan 6.0.3.0 needs on Nextflow versions before 26.04.

## Continuous integration

GitHub Actions runs both examples on every push and pull request. Every Monday, it also runs Example 1 against InterProScan's `main` branch, so a change in InterProScan that would break pipelines like this one is caught before it is released.
