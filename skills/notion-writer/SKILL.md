# Notion Writer Skill

When asked to write a dossier to Notion, use the Notion API via HTTP requests.

## Configuration
- API Key: env var NOTION_API_KEY
- Database ID: env var NOTION_DATABASE_ID (31dbf58b888480aabe88d166f998a565)

## Create a Dossier Page
POST https://api.notion.com/v1/pages

Headers:
  Authorization: Bearer <NOTION_API_KEY>
  Notion-Version: 2022-06-28
  Content-Type: application/json

Body structure:
  parent.database_id = NOTION_DATABASE_ID
  properties:
    Target Name (title)
    CORA Score (number, out of 45)
    Evidence Level (select: red / yellow / green)
    CRC Subtype (multi_select: MSI, MSS, KRAS-mut, BRAF-mut, CMS1, CMS2, CMS3, CMS4)
    Status (select: In Review / Ready / Watching / Deprioritised)
    Dossier Date (date, YYYY-MM-DD)
    Lead DOI (url)
    Study Count (number)
  children: paragraph blocks containing the full 10-section dossier body

## 10-Section Dossier Format
1. Target summary and aliases
2. CRC subtype context
3. Mechanism of action
4. Evidence table (all papers, model systems, key findings)
5. CORA score breakdown (all 9 dimensions with justification)
6. DEVIL falsification report (5 challenges and verdict)
7. PATENT competitive landscape
8. Combination hypotheses
9. Recommended next experiments
10. Open questions and watch list

## Update a Page
PATCH https://api.notion.com/v1/pages/<page_id>
Use to update status or score after DEVIL review.

## Append Blocks to a Page
PATCH https://api.notion.com/v1/blocks/<page_id>/children
Use to add new evidence sections as more papers come in.
