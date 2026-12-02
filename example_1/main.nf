/*
 * Example pipeline: run InterProScan 6 as part of a Nextflow pipeline,
 * then pass its results to a downstream step.
 *
 *   FASTA --> PREPARE_INTERPROSCAN --> INTERPROSCAN --> SUMMARISE_DOMAINS
 */
include { PREPARE_INTERPROSCAN; INTERPROSCAN } from './subworkflows/interproscan6/workflows/interproscan.nf'
include { SUMMARISE_DOMAINS                  } from './modules/summarise_domains'

workflow {
    applications = params.applications.tokenize(',')*.trim()*.toLowerCase()
    formats      = params.formats.tokenize(',')*.trim()*.toLowerCase()

    // 1. Parse the InterProScan applications config for the selected analyses
    PREPARE_INTERPROSCAN(
        file("${projectDir}/subworkflows/interproscan6/conf/applications.config"),
        applications,
        params.useGpu
    )
    apps_config = PREPARE_INTERPROSCAN.out.apps_config.val

    // InterProScan only needs a data directory if an analysis uses data files (e.g. Pfam)
    data_dir = ""
    if (uk.ac.ebi.interpro.InterProScan.getAppsWithData(applications, apps_config)) {
        data_dir = file(params.datadir)
        data_dir.mkdirs()
    }

    out_dir = file(params.outdir)
    out_dir.mkdirs()
    fasta = file(params.input)

    // 2. Run InterProScan. The arguments are positional: see the take: block in
    //    subworkflows/interproscan6/workflows/interproscan.nf
    INTERPROSCAN(
        channel.fromPath(fasta),
        applications,
        apps_config,
        data_dir,
        out_dir.resolve(fasta.name),   // output prefix, e.g. results/proteins.faa
        formats,
        params.interpro.toString(),    // e.g. "111.0": --interpro 111.0 on the command line is read as a number
        params.interproscanVersion,
        "InterProScan",
        params.noMatchesApi,
        params.matchesApiUrl,
        params.matchesApiChunkSize,
        params.matchesApiMaxRetries,
        params.batchSize,
        params.subBatchSize,
        false,                         // nucleic: this example uses protein input
        params.skipReprLocations,
        params.goterms,
        params.pathways,
        params.globus,
        !params.skipInterproVersionCheck
    )

    // 3. Downstream step: INTERPROSCAN emits a list of all output files, so pick out the TSV
    tsv = INTERPROSCAN.out
        .flatten()
        .filter { f -> f.name.endsWith('.tsv') }

    SUMMARISE_DOMAINS(tsv)
}
