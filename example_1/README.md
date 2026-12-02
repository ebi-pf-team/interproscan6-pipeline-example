# Example 1: include InterProScan's workflows

This pipeline includes InterProScan's Nextflow workflows directly, so InterProScan runs as part of the pipeline:

```
proteins.faa ──> PREPARE_INTERPROSCAN ──> INTERPROSCAN ──> SUMMARISE_DOMAINS
```

Because everything runs in a single Nextflow run, InterProScan's tasks share the pipeline's resume, executor settings, reports and trace.

## Run it

```bash
git clone --recurse-submodules https://github.com/ebi-pf-team/interproscan6-pipeline-example.git
cd interproscan6-pipeline-example/example_1
nextflow run . -profile docker
```

If you cloned without `--recurse-submodules`, run `git submodule update --init` first.

To run other analyses or use your own sequences:

```bash
nextflow run . -profile docker \
    --input my_proteins.faa \
    --applications pfam,smart,coils \
    --datadir /path/to/ips6-data
```

Analyses such as Pfam need data files. InterProScan downloads them into `--datadir` the first time they are used. See `nextflow.config` for all parameters.

## Files

| Path                             | Purpose                                                                                 |
|----------------------------------|-----------------------------------------------------------------------------------------|
| `main.nf`                        | Calls `PREPARE_INTERPROSCAN` and `INTERPROSCAN`, then passes the TSV to the downstream step |
| `nextflow.config`                | Parameters, and InterProScan's base config and container profiles                       |
| `subworkflows/interproscan6/`    | InterProScan, as a Git submodule pinned to a release                                   |
| `lib/`, `bin/`, `assets/`        | Copied from the submodule (see step 2 below). Don't edit these by hand.                 |
| `scripts/sync-interproscan.sh`   | Copies InterProScan's `lib/`, `bin/` and `assets/` from the submodule                   |
| `modules/summarise_domains/`     | The downstream step. Replace it with your own processes.                                |
| `proteins.faa`                   | Example input                                                                           |

## Build it yourself

These are the steps used to create this example. Follow them to add InterProScan to your own pipeline.

### 1. Add InterProScan as a Git submodule

From the root of your pipeline's Git repository:

```bash
git submodule add https://github.com/ebi-pf-team/interproscan6.git subworkflows/interproscan6

# Pin the submodule to a release
cd subworkflows/interproscan6
git checkout 6.0.3.0
cd ../..

git add .gitmodules subworkflows/interproscan6
git commit -m "Add InterProScan 6.0.3.0 as a submodule"
```

Anyone who clones your pipeline then needs `git clone --recurse-submodules` (or `git submodule update --init`) to get InterProScan.

### 2. Copy InterProScan's `lib/`, `bin/` and `assets/` files

Nextflow only uses the `lib/`, `bin/` and `assets/` directories of the pipeline that is launched, not those of included workflows. InterProScan needs all three:

- `lib/`: Groovy helper classes and Java libraries
- `bin/`: scripts that InterProScan's processes run
- `assets/`: placeholder files that InterProScan loads from `${projectDir}/assets`

Copy them into your pipeline. You can copy [`scripts/sync-interproscan.sh`](scripts/sync-interproscan.sh) into your own repository and run it:

```bash
./scripts/sync-interproscan.sh
git add lib bin assets
```

Or copy them by hand:

```bash
cp -r subworkflows/interproscan6/lib subworkflows/interproscan6/bin subworkflows/interproscan6/assets .
```

> [!WARNING]
> The sync script replaces `bin/` completely, so don't keep your own scripts there. This example keeps its downstream script in `modules/summarise_domains/` and passes it to the process as an input instead.

> [!NOTE]
> The sync script also applies a one-line fix to the copied `lib/` for a bug in InterProScan 6.0.3.0 (`PREPARE_INTERPROSCAN` fails with `Missing process or function toURI()`). If you copy the files by hand, make the same change in `lib/uk/ac/ebi/interpro/InterProScan.groovy`: replace `appsConfigFile.toURI()` with `appsConfigFile.toUri()`. This step won't be needed once the fix is in an InterProScan release.

### 3. Configure your pipeline

In `nextflow.config`, include InterProScan's base config and container profiles, and define the parameters the base config reads:

```groovy
params {
    cpus       = 1   // CPUs for multi-threaded InterProScan processes
    maxWorkers = 0   // maximum number of CPUs used by the local executor (0 = no limit)
}

// Resource labels used by InterProScan's processes
includeConfig "subworkflows/interproscan6/conf/profiles/base.config"

profiles {
    docker      { includeConfig "subworkflows/interproscan6/conf/profiles/docker.config" }
    singularity { includeConfig "subworkflows/interproscan6/conf/profiles/singularity.config" }
}
```

InterProScan's container images are defined in its modules, so the profiles only need to enable a container runtime. See [`nextflow.config`](nextflow.config) for the full file, including all of InterProScan's parameters.

### 4. Include InterProScan in your workflow

In `main.nf`, include `PREPARE_INTERPROSCAN` and `INTERPROSCAN`, then use `INTERPROSCAN`'s output in your downstream processes. See [`main.nf`](main.nf) for the full, commented workflow. The key parts are:

```groovy
include { PREPARE_INTERPROSCAN; INTERPROSCAN } from './subworkflows/interproscan6/workflows/interproscan.nf'

workflow {
    // Parse InterProScan's applications config for the selected analyses
    PREPARE_INTERPROSCAN(
        file("${projectDir}/subworkflows/interproscan6/conf/applications.config"),
        applications,
        params.useGpu
    )
    apps_config = PREPARE_INTERPROSCAN.out.apps_config.val

    // Run InterProScan (21 positional arguments: see main.nf)
    INTERPROSCAN(channel.fromPath(fasta), applications, apps_config, data_dir, /* ... */)

    // INTERPROSCAN emits a list of all output files: pick out the TSV for the next step
    tsv = INTERPROSCAN.out.flatten().filter { f -> f.name.endsWith('.tsv') }
    SUMMARISE_DOMAINS(tsv)
}
```

> [!IMPORTANT]
> The arguments of `INTERPROSCAN` are positional, and they can change between InterProScan releases. Check the `take:` block in `subworkflows/interproscan6/workflows/interproscan.nf` for the release you are using.

## Update InterProScan

```bash
cd subworkflows/interproscan6
git fetch --tags
git checkout <new-version>
cd ../..
./scripts/sync-interproscan.sh
```

Then:

1. Set `interproscanVersion` in `nextflow.config` to the new version.
2. Check the `take:` block of `subworkflows/interproscan6/workflows/interproscan.nf`, and update the `INTERPROSCAN` call in `main.nf` if the arguments have changed.
3. Commit the submodule and the copied files:

   ```bash
   git add subworkflows/interproscan6 lib bin assets nextflow.config main.nf
   git commit -m "Update InterProScan to <new-version>"
   ```
