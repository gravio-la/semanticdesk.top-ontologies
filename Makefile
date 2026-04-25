# Ontology project — generate, validate, deploy, document
# Requires: nix develop (or a venv with linkml, pylode, pyshacl on PATH)
SCHEMA ?= src/schema.yaml
OUTDIR ?= generated
DOCSDIR ?= docs
ENDPOINT ?= http://localhost:8890/sparql-graph-crud
GRAPH_ONTO := https://semanticdesk.top/ontology/
GRAPH_SHACL := https://semanticdesk.top/ontology/shacl

.PHONY: generate validate deploy document serve-docs clean all

# gen-project: OWL, JSON-LD, Shex, etc. under $(OUTDIR)/
# gen-shacl: written to $(OUTDIR)/shacl/ (onto-generate from ontology-infra is optional)
generate:
	@command -v gen-project >/dev/null 2>&1 || (echo "Run: nix develop   # then: make generate"; false)
	gen-project -d $(OUTDIR) -X python -X sqlddl -X kubernetes -X excel -X graphql -X protobuf $(SCHEMA)
	mkdir -p $(OUTDIR)/shacl
	gen-shacl --non-closed $(SCHEMA) -f ttl > $(OUTDIR)/shacl/$$(basename $(SCHEMA) .yaml).shacl.ttl

validate: generate
	./tests/validate.sh $(SCHEMA) data/sample-instances.ttl $(OUTDIR)

deploy: generate
	@echo "Set ENDPOINT and ensure onto-deploy (ontology-toolkit) is on PATH for automatic deploy."
	@echo "Example graphs: $(GRAPH_ONTO) and $(GRAPH_SHACL)"
	@if command -v onto-deploy >/dev/null 2>&1; then \
		onto-deploy $(OUTDIR)/owl/$$(basename $(SCHEMA) .yaml).owl.ttl --endpoint $(ENDPOINT) --graph $(GRAPH_ONTO); \
		onto-deploy $(OUTDIR)/shacl/$$(basename $(SCHEMA) .yaml).shacl.ttl --endpoint $(ENDPOINT) --graph $(GRAPH_SHACL); \
	else \
		echo "onto-deploy not found; load OWL/SHACL manually (e.g. curl SPARQL Graph Store protocol)."; \
	fi

# LinkML markdown datadict (see docs/index.md). For OWL-based HTML, use optional pylode/widoco on the generated OWL.
document: generate
	@command -v gen-doc >/dev/null 2>&1 || (echo "Run: nix develop  # (gen-doc from linkml)"; false)
	rm -rf $(DOCSDIR) && mkdir -p $(DOCSDIR)
	gen-doc -d $(DOCSDIR) $(SCHEMA)

serve-docs: document
	python3 -m http.server 8080 --directory $(DOCSDIR) &
	@echo "Docs at http://127.0.0.1:8080 (Ctrl+C to stop server in foreground)"
	@wait

clean:
	rm -rf $(OUTDIR) $(DOCSDIR)

all: generate validate document
