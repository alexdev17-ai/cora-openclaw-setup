# API Reference for CORA Agents

Practical reference for the three literature APIs the agents call. Includes curl examples the deploying agent can use to verify connectivity.

---

## 1. PubMed E-utilities (SCOUT -- primary search)

SCOUT uses E-utilities to search PubMed abstracts. Two endpoints: **ESearch** (find PMIDs) then **EFetch** (retrieve abstracts).

### Base URLs
- ESearch: `https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi`
- EFetch: `https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi`

### Rate Limits
- **Without API key:** 3 requests/second (sufficient for CORA's ~700 abstracts/week)
- **With API key:** 10 requests/second
- Register at `https://www.ncbi.nlm.nih.gov/account/` for an API key (optional but recommended)

### Authentication
Add `&api_key=YOUR_KEY` to any request. Or set in openclaw.json env vars:
```json5
{
  env: {
    vars: {
      NCBI_API_KEY: "your-key-here",
    },
  },
}
```

### ESearch -- Find PMIDs matching a query

```bash
# Example: CRISPR screens in CRC, 2024-2026
curl -sk "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi?db=pubmed&retmode=json&retmax=100&term=(%22colorectal+cancer%22)+AND+(%22CRISPR+screen%22)+AND+(%222024%22[pdat]:%222026%22[pdat])"
```

**Parameters:**
| Parameter | Value | Purpose |
|-----------|-------|---------|
| `db` | `pubmed` | Database to search |
| `term` | URL-encoded query | PubMed query (same syntax as web) |
| `retmode` | `json` | Return JSON (default is XML) |
| `retmax` | `100` | Max results to return (default 20, max 10000) |
| `datetype` | `pdat` | Date type: publication date |
| `mindate` | `2024/01/01` | Start date (alternative to `[pdat]` in query) |
| `maxdate` | `2026/12/31` | End date |
| `usehistory` | `y` | Store results on server for batch retrieval |

**Response (JSON):**
```json
{
  "esearchresult": {
    "count": "42",
    "retmax": "42",
    "idlist": ["39876543", "39654321", "..."],
    "querytranslation": "..."
  }
}
```

### EFetch -- Retrieve abstracts by PMID

```bash
# Fetch abstracts for specific PMIDs (XML format with abstract text)
curl -sk "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/efetch.fcgi?db=pubmed&id=39876543,39654321&rettype=abstract&retmode=xml"
```

**Parameters:**
| Parameter | Value | Purpose |
|-----------|-------|---------|
| `db` | `pubmed` | Database |
| `id` | comma-separated PMIDs | Up to 200 PMIDs per request |
| `rettype` | `abstract` | Return type |
| `retmode` | `xml` | XML gives structured fields (title, abstract, authors, DOI) |

**Key XML fields in response:**
```xml
<PubmedArticle>
  <MedlineCitation>
    <PMID>39876543</PMID>
    <Article>
      <ArticleTitle>Title here</ArticleTitle>
      <Abstract>
        <AbstractText>Full abstract text...</AbstractText>
      </Abstract>
      <AuthorList>
        <Author><LastName>Smith</LastName><Initials>J</Initials></Author>
      </AuthorList>
      <ELocationID EIdType="doi">10.1234/example</ELocationID>
    </Article>
    <MedlineJournalInfo>
      <MedlineTA>J Clin Oncol</MedlineTA>
    </MedlineJournalInfo>
  </MedlineCitation>
</PubmedArticle>
```

### Batch Pattern for SCOUT

SCOUT should follow this pattern per query group:

```
1. ESearch with query -> get PMID list
2. Deduplicate against processed-papers.md
3. EFetch in batches of 200 PMIDs -> get abstracts
4. Score each abstract 1-10
5. Queue >= 6 for ANALYST
```

### Verification Test -- VERIFY

```bash
# Should return JSON with a count > 0 and a list of PMIDs
curl -sk "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi?db=pubmed&retmode=json&retmax=5&term=(%22colorectal+cancer%22)+AND+(%22novel+target%22)+AND+(%222025%22[pdat]:%222026%22[pdat])"
```

---

## 2. PMC Open Access Web Service (ANALYST -- full text retrieval)

ANALYST uses this to download full-text papers from the PMC Open Access Subset. Not all PubMed papers are in PMC OA -- only open access articles.

### Base URL
`https://www.ncbi.nlm.nih.gov/pmc/utils/oa/oa.fcgi`

### Rate Limits
Same as E-utilities: 3 req/s without key, 10 req/s with key.

### Lookup by PMCID

```bash
# Check if a paper has downloadable full text
curl -sk "https://www.ncbi.nlm.nih.gov/pmc/utils/oa/oa.fcgi?id=PMC5334499"
```

**Response (XML):**
```xml
<OA>
  <responseDate>2026-03-08 10:00:00</responseDate>
  <records returned-count="2" total-count="2">
    <record id="PMC5334499" citation="World J Radiol. 2017 Feb 28; 9(2):27-33"
            license="CC BY-NC" retracted="no">
      <link format="tgz" updated="2017-03-17 13:10:45"
            href="ftp://ftp.ncbi.nlm.nih.gov/pub/pmc/oa_package/8e/71/PMC5334499.tar.gz"/>
      <link format="pdf" updated="2017-03-03 06:05:17"
            href="ftp://ftp.ncbi.nlm.nih.gov/pub/pmc/oa_pdf/8e/71/WJR-9-27.PMC5334499.pdf"/>
    </record>
  </records>
</OA>
```

### Get recent OA papers by date range

```bash
# All OA papers updated since a specific date (returns up to 1000, use resumptionToken for more)
curl -sk "https://www.ncbi.nlm.nih.gov/pmc/utils/oa/oa.fcgi?from=2026-03-01"

# Filter to PDFs only
curl -sk "https://www.ncbi.nlm.nih.gov/pmc/utils/oa/oa.fcgi?from=2026-03-01&format=pdf"

# Date range
curl -sk "https://www.ncbi.nlm.nih.gov/pmc/utils/oa/oa.fcgi?from=2026-03-01&until=2026-03-08"
```

### Pagination

Results are capped at 1000 per request. If more exist, the response includes a `<resumption>` element:
```xml
<resumption>
  <link token="1102623!20260301000000!!!a1e8c64fd7952a09"
        href="https://www.ncbi.nlm.nih.gov/pmc/utils/oa/oa.fcgi?resumptionToken=1102623!20260301000000!!!a1e8c64fd7952a09"/>
</resumption>
```

Use the `resumptionToken` parameter to get the next page:
```bash
curl -sk "https://www.ncbi.nlm.nih.gov/pmc/utils/oa/oa.fcgi?resumptionToken=1102623!20260301000000!!!a1e8c64fd7952a09"
```

### PMID to PMCID Conversion

ANALYST receives PMIDs from SCOUT but needs PMCIDs for this API. Use the ID Converter:

```bash
# Convert PMID to PMCID
curl -sk "https://www.ncbi.nlm.nih.gov/pmc/utils/idconv/v1.0/?ids=39876543&format=json"
```

**Response:**
```json
{
  "records": [
    {
      "pmid": "39876543",
      "pmcid": "PMC12345678",
      "doi": "10.1234/example"
    }
  ]
}
```

If the paper has no PMCID, it is not in PMC and full text is not available through this service. ANALYST should log it as `INACCESSIBLE` and extract what it can from the abstract.

### Full Text Retrieval Pattern for ANALYST

```
1. Receive PMID list from SCOUT queue
2. Convert PMIDs to PMCIDs via ID Converter (batch up to 200)
3. For each PMCID: call OA API to get download link
4. Download tgz (contains JATS XML with structured full text)
5. Parse JATS XML for: methods, results, figures, tables
6. If no PMCID: fall back to abstract-only extraction
```

### Important: August 2026 Migration

PMC is migrating from FTP to AWS Cloud Service in August 2026. The OA Web Service API and FTP will remain available during a transition period (Feb-Aug 2026). After August 2026, use the PMC Cloud Service on AWS instead. Monitor: https://ncbiinsights.ncbi.nlm.nih.gov/2026/02/12/pmc-article-dataset-distribution-services/

### Verification Test -- VERIFY

```bash
# Should return XML with record info and download links
curl -sk "https://www.ncbi.nlm.nih.gov/pmc/utils/oa/oa.fcgi?id=PMC5334499"
```

---

## 3. Europe PMC API (SCOUT -- preprint search)

SCOUT uses Europe PMC for preprint searches (bioRxiv, medRxiv) that are not yet indexed in PubMed.

### Base URL
`https://www.ebi.ac.uk/europepmc/webservices/rest/search`

### Rate Limits
No authentication required. Fair use policy applies.

### Search

```bash
# CRC preprints with in vivo data
curl -sk "https://www.ebi.ac.uk/europepmc/webservices/rest/search?query=(TITLE:%22colorectal+cancer%22)+AND+(METHODS:(%22in+vivo%22+OR+%22PDX%22+OR+%22organoid%22))+AND+(SRC:PPR)&format=json&pageSize=25&sort=DATE_CREATED+desc"
```

**Parameters:**
| Parameter | Value | Purpose |
|-----------|-------|---------|
| `query` | Europe PMC query syntax | Search query |
| `format` | `json` | Return format (json or xml) |
| `pageSize` | `25` | Results per page (max 1000) |
| `sort` | `DATE_CREATED desc` | Sort by date, newest first |
| `cursorMark` | `*` (then value from response) | Pagination cursor |

**Key query syntax differences from PubMed:**
- `SRC:PPR` -- preprints only
- `SRC:MED` -- PubMed/MEDLINE only
- `TITLE:"term"` -- search title field
- `METHODS:"term"` -- search methods section (preprints only)
- Date filter: `FIRST_PDATE:[2025-01-01 TO 2026-12-31]`

**Response (JSON):**
```json
{
  "resultList": {
    "result": [
      {
        "id": "PPR:PPR987654",
        "title": "...",
        "authorString": "Smith J, ...",
        "doi": "10.1101/2026.01.15.987654",
        "firstPublicationDate": "2026-01-15",
        "abstractText": "...",
        "source": "PPR"
      }
    ]
  },
  "nextCursorMark": "AoE..."
}
```

### Verification Test -- VERIFY

```bash
# Should return JSON with preprint results
curl -sk "https://www.ebi.ac.uk/europepmc/webservices/rest/search?query=(TITLE:%22colorectal+cancer%22)+AND+(SRC:PPR)&format=json&pageSize=5&sort=DATE_CREATED+desc"
```

---

## 4. Semantic Scholar API (SCOUT -- citation graph)

Used for finding related papers and citation context. Free tier: 100 requests/minute.

### Base URL
`https://api.semanticscholar.org/graph/v1`

### Search by keyword

```bash
curl -sk "https://api.semanticscholar.org/graph/v1/paper/search?query=colorectal+cancer+CRISPR+screen&limit=10&fields=title,authors,year,abstract,externalIds,citationCount"
```

### Get paper details by DOI

```bash
curl -sk "https://api.semanticscholar.org/graph/v1/paper/DOI:10.1234/example?fields=title,abstract,authors,year,references,citations,externalIds"
```

### Get citing papers

```bash
curl -sk "https://api.semanticscholar.org/graph/v1/paper/DOI:10.1234/example/citations?fields=title,year,authors&limit=50"
```

### Verification Test -- VERIFY

```bash
# Should return JSON with paper search results
curl -sk "https://api.semanticscholar.org/graph/v1/paper/search?query=colorectal+cancer+novel+target&limit=3&fields=title,year"
```

---

## 5. Quick Connectivity Test -- VERIFY

Run all four tests after server setup to confirm API access:

```bash
echo "=== PubMed ESearch ==="
curl -sk -o /dev/null -w "%{http_code}" "https://eutils.ncbi.nlm.nih.gov/entrez/eutils/esearch.fcgi?db=pubmed&retmode=json&retmax=1&term=colorectal+cancer"

echo -e "\n=== PMC OA Service ==="
curl -sk -o /dev/null -w "%{http_code}" "https://www.ncbi.nlm.nih.gov/pmc/utils/oa/oa.fcgi?id=PMC5334499"

echo -e "\n=== Europe PMC ==="
curl -sk -o /dev/null -w "%{http_code}" "https://www.ebi.ac.uk/europepmc/webservices/rest/search?query=colorectal+cancer&format=json&pageSize=1"

echo -e "\n=== Semantic Scholar ==="
curl -sk -o /dev/null -w "%{http_code}" "https://api.semanticscholar.org/graph/v1/paper/search?query=colorectal+cancer&limit=1"

# Expected: all return 200
```
