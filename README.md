# semanticdesk.top – Semantic Desktop Ontologies

Canonical **LinkML** schema for the [semanticdesk.top](https://semanticdesk.top) personal
semantic data fabric: stable **Artifact** identity, **Manifestation** at a location
within a **Realm**, **AccessEvent** / **Context** for kernel-level tracing, and
multi-hash similarity (**Hash** with algorithm + scope) for exact and perceptual
duplicates across filesystem boundaries.

**Published vocabulary IRI:** `http://semanticdesk.top/ontology#` (prefix `sdtop`)  
**Entity / instance IRI base:** `http://semanticdesk.top/entity#` (prefix `sdtopent`)  
**Version (schema):** 0.2.0

## Relation to the file indexer

The Rust indexer
([graviola-filesystem-metadata-extractor](https://github.com/gravio-la/) / workspace
`metadata-extraction/rust-analyzer`) produces RDF triples that conform to this model.
The ingestion architecture and triple-store configuration are documented in
`.cursor/rules/semanticdesktop-overall-vision.mdc` in the indexer workspace.

## Layout

| Path | Role |
|------|------|
| `src/schema.yaml` | Umbrella schema (imports) |
| `src/types.yaml` | Enums: hash, realm, scan, access |
| `src/core.yaml` | Artifact, Manifestation, Realm, MountPoint, Hash, ScanRun, ExtractionEvent |
| `src/metadata.yaml` | Mixins: GeoLocated, image/audio/document metadata |
| `src/access.yaml` | AccessEvent, Process, Context |
| `data/sample-instances.ttl` | Example data for SHACL validation |
| `queries/competency-questions.rq` | Main CQ1 query (dedup) |
| `queries/cq1-` … `cq4-*.rq` | Full competency set: cross-realm, perceptual, removable-only, access stream |
| `generated/` | Produced by `make generate` (OWL, SHACL, JSON Schema) |
| `docs/` | HTML from `make document` (pylode) |
| `tests/validate.sh` | pyshacl: data + SHACL + ontology graph |

## Prefixes (core)

| Prefix | Namespace |
|--------|-----------|
| `sdtop` | `http://semanticdesk.top/ontology#` |
| `sdtopent` | `http://semanticdesk.top/entity#` |
| `nie` / `nfo` / `nco` / `nmm` / `nao` | Semantic Desktop (Nepomuk) – **narrow** / `exact_mappings` only |
| `prov` | PROV (activity provenance) |

Mappings to NIE/NFO/NMM are **equivalence or narrow** links, not direct adoption of
their URIs as first-class `slot_uri` for new slots—aligning with the overall vision.

## Build

```bash
nix develop   # from gravio-la/linkml-ontology-development-template
make all      # generate + SHACL-validate + pylode HTML docs
```

| Target | Description |
|--------|-------------|
| `make generate` | `onto-generate` → `generated/owl/`, `shacl/`, etc. |
| `make validate` | pyshacl on `data/sample-instances.ttl` |
| `make document` | `gen-doc` (LinkML) → `docs/*.md` with `index.md` |
| `make serve-docs` | `python3 -m http.server` in `docs/` (browse `index.md` as static file) |
| `make deploy` | `onto-deploy` to `ENDPOINT` (default Virtuoso CRUD) – set graph IRIs in Makefile |
| `make clean` | Remove `generated/`, `docs/` |

**SPARQL (Jena `arq` over generated OWL + sample data):**

```bash
make generate
arq --data generated/owl/schema.owl.ttl --data data/sample-instances.ttl --query queries/competency-questions.rq
# Optional: arq --query queries/cq1-artifacts-by-realm-dedup.rq  # … cq2–cq4
```

SHACL validation requires a literal `sdtop:id` on each `linkml:identifier` class instance when using
`gen-shacl` — the sample data demonstrates this. Pure RDF with only subject IRIs and no `id` triple
remains valid Turtle but will not pass SHACL with the default linkml SHACL.

## License

- **Source** (LinkML `.yaml`, Makefile, scripts): [MIT](LICENSE)  
- **Published ontology terms** (vocabulary for reuse in RDF data): [CC-BY-4.0](ONTOLOGY-LICENSE)
