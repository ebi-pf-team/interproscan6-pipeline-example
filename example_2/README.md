# Example 2: call `nextflow run` from a process

This pipeline runs InterProScan as a separate Nextflow pipeline, by calling `nextflow run` inside one of its processes:

```
proteins.faa ──> RUN_INTERPROSCAN (nextflow run ebi-pf-team/interproscan6) ──> SUMMARISE_DOMAINS
```

It's the quick-and-dirty approach: you don't need a submodule or any copied files, but InterProScan runs as a black box (see [Trade-offs](#trade-offs)). For the fully integrated approach, see [Example 1](../example_1/).

## Run it

```bash
git clone https://github.com/ebi-pf-team/interproscan6-pipeline-example.git
cd interproscan6-pipeline-example/example_2
nextflow run . -profile docker
```

To run other analyses, use your own sequences, or use a different InterProScan release:

```bash
nextflow run . -profile docker \
    --input my_proteins.faa \
    --applications pfam,smart,coils \
    --datadir /path/to/ips6-data \
    --interproscanVersion 6.0.3.0
```

See `nextflow.config` for all parameters.

## Files

| Path                         | Purpose                                                                         |
|------------------------------|---------------------------------------------------------------------------------|
| `main.nf`                    | The `RUN_INTERPROSCAN` process, and the workflow that connects it to the downstream step |
| `nextflow.config`            | Parameters, and profiles that set the container runtime for both pipelines      |
| `modules/summarise_domains/` | The downstream step. Replace it with your own processes.                        |
| `proteins.faa`               | Example input                                                                   |

## Build it yourself

You only need two things: a process that runs InterProScan, and a config that tells it which container runtime to use.

### 1. Write a process that runs InterProScan

The process runs `nextflow run` and declares InterProScan's output files as its outputs, so the next step can use them. See [`main.nf`](main.nf) for the full version.

```groovy
process RUN_INTERPROSCAN {
    executor 'local'   // this process only supervises the inner run, so keep it off the scheduler

    input:
    path fasta

    output:
    path "results/*.tsv", emit: tsv

    script:
    def data_dir = file(params.datadir).toAbsolutePath()
    """
    export NXF_ANSI_LOG=false     # plain log output, readable in .command.log
    export NXF_SYNTAX_PARSER=v2   # InterProScan needs this on Nextflow versions before 26.04

    nextflow run ebi-pf-team/interproscan6 \\
        -r ${params.interproscanVersion} \\
        -profile ${params.interproscanProfile} \\
        --input ${fasta} \\
        --outdir results \\
        --outprefix ${fasta.name} \\
        --applications ${params.applications} \\
        --formats tsv,json \\
        --datadir ${data_dir}
    """
}

workflow {
    RUN_INTERPROSCAN(channel.fromPath(params.input))
    SUMMARISE_DOMAINS(RUN_INTERPROSCAN.out.tsv)   // your downstream step
}
```

Points to note:

- **No container.** The process runs Nextflow on the host, and the inner Nextflow run starts InterProScan's own containers.
- **`-r` pins the InterProScan release.** Nextflow downloads that release from GitHub the first time it runs.
- **`--datadir` must be an absolute path.** Each task runs in its own work directory, so a relative path would download InterProScan's data again for every run.

### 2. Configure the container runtime for both pipelines

Your pipeline's downstream processes and the inner InterProScan run both need a container runtime. In `nextflow.config`, make each profile set both:

```groovy
profiles {
    docker      { docker.enabled      = true; params.interproscanProfile = "docker"      }
    singularity { singularity.enabled = true; params.interproscanProfile = "singularity" }
}
```

See [`nextflow.config`](nextflow.config) for the full file.

## Trade-offs

Compared with [Example 1](../example_1/):

- **Nextflow and Java must be installed on the host** where `RUN_INTERPROSCAN` runs. Set `--nextflowBin` if `nextflow` isn't on the `PATH`.
- **Resume is all or nothing.** If the inner run fails partway through, running the pipeline again with `-resume` reruns InterProScan from the start.
- **InterProScan's tasks are hidden from your pipeline.** They don't appear in its reports, timeline or trace, and your pipeline's executor and resource settings don't apply to them. The inner run's log is in the `RUN_INTERPROSCAN` task directory (`.command.log`).
- **On a cluster, keep `RUN_INTERPROSCAN` on the local executor.** It only supervises the inner run. To submit InterProScan's jobs to a scheduler, give the inner run a scheduler profile, for example `--interproscanProfile slurm,singularity`.
