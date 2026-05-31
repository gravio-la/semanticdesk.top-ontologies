# Ontology project — generate, validate, deploy, document
# Requires: nix develop (or a venv with linkml, pylode, pyshacl on PATH)
# Widoco: use onto-document (ontology-toolkit) or widoco from the dev shell, else Docker
SCHEMA ?= src/schema.yaml
OUTDIR ?= generated
DOCSDIR ?= docs
WIDOCO_VERSION ?= v1.4.25
OWL_FILE := $(OUTDIR)/owl/$(basename $(notdir $(SCHEMA)) .yaml).owl.ttl
ENDPOINT ?= http://localhost:8890/sparql-graph-crud
GRAPH_ONTO := https://semanticdesk.top/ontology/
GRAPH_SHACL := https://semanticdesk.top/ontology/shacl

.PHONY: generate generate-graviola validate deploy document serve-docs clean all

# gen-project: OWL, JSON-LD, Shex, etc. under $(OUTDIR)/
# gen-shacl: written to $(OUTDIR)/shacl/ (onto-generate from ontology-infra is optional)
generate:
	@command -v gen-project >/dev/null 2>&1 || (echo "Run: nix develop   # then: make generate"; false)
	gen-project -d $(OUTDIR) -X python -X sqlddl -X kubernetes -X excel -X graphql -X protobuf $(SCHEMA)
	mkdir -p $(OUTDIR)/shacl
	gen-shacl --non-closed $(SCHEMA) -f ttl > $(OUTDIR)/shacl/$$(basename $(SCHEMA) .yaml).shacl.ttl

# Graviola JSON Schema: class references as #/definitions/$ref (requires inlined: true on LinkML slots).
GRAVIOLA_JSON ?= $(OUTDIR)/jsonschema/schema.graviola.schema.json
generate-graviola:
	mkdir -p $(dir $(GRAVIOLA_JSON))
	nix run .#generate-graviola -- $(SCHEMA) -o $(GRAVIOLA_JSON)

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

# WIDOCO: HTML + WebVOWL from generated OWL (see https://dgarijo.github.io/Widoco/ )
document: generate
	rm -rf $(DOCSDIR) && mkdir -p $(DOCSDIR)
	@if command -v onto-document >/dev/null 2>&1; then \
		onto-document $(SCHEMA) --output-dir $(DOCSDIR) --format widoco; \
	elif command -v widoco >/dev/null 2>&1; then \
		widoco -ontFile $(OWL_FILE) -outFolder $(DOCSDIR) -rewriteAll -webVowl -lang en; \
	else \
		test -f $(OWL_FILE) || (echo "Missing $(OWL_FILE) (run: make generate; check gen-project OWL name under $(OUTDIR)/owl/)" >&2; exit 1); \
		rm -f /tmp/semanticdesk-widoco-ontology.ttl; \
		cp -f $(OWL_FILE) /tmp/semanticdesk-widoco-ontology.ttl; \
		chmod a+r /tmp/semanticdesk-widoco-ontology.ttl; \
		chmod a+rwx $(DOCSDIR); \
		docker run --rm \
			-v /tmp/semanticdesk-widoco-ontology.ttl:/data/input.owl:ro \
			-v "$$(pwd)/$(DOCSDIR):/data/docs" \
			ghcr.io/dgarijo/widoco:$(WIDOCO_VERSION) \
			-ontFile /data/input.owl -outFolder /data/docs \
			-rewriteAll -webVowl -lang en; \
		ec=$$?; \
		rm -f /tmp/semanticdesk-widoco-ontology.ttl; \
		exit $$ec; \
	fi

serve-docs: document
	python3 -m http.server 8080 --directory $(DOCSDIR) &
	@echo "Docs at http://127.0.0.1:8080 (Ctrl+C to stop server in foreground)"
	@wait

clean:
	rm -rf $(OUTDIR) $(DOCSDIR)

all: generate validate document
