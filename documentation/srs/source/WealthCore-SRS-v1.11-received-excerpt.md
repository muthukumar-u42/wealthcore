# WealthCore SRS v1.11 — Received Excerpt (verbatim)

> **Read me first.** This file holds the parts of the v1.11 baseline that were available verbatim when v2.0 was written. The middle of the v1.11 document (roughly 28,000 characters, sections 2.4 tail through 26 head) was **not** available word for word to the author of v2.0. Under v2.0 §1.4 (incorporation by reference), the full v1.11 text stays normative. **Action for the owner:** paste the full v1.11 text into `source/WealthCore-SRS-v1.11-full.md` so the traceability matrix in `00-master-srs.md` Appendix B can be checked line by line.

---

WealthCore
Software Requirements Specification (SRS)
Version: 1.11 — Consolidated
Organization: TerraFortuna Technologies Pvt. Ltd.
License: Apache License 2.0
Status: Baseline for application-level elaboration and implementation

## 1. Project Overview
### 1.1 Purpose
WealthCore is a simulated enterprise securities-processing and wealth-management application estate designed to represent a mature financial institution.
The system will provide a realistic combination of mainframe and distributed Java applications, demonstrating the complexity, dependencies, operational processes and business rules found in large investment banks and wealth-management organizations.
The primary objectives are:
- Build a realistic multi-application financial processing estate.
- Provide substantial mainframe COBOL, DB2, VSAM, CICS and JCL source.
- Provide complementary Java and Spring Boot applications.
- Demonstrate end-to-end business processes across applications.
- Support legacy application discovery and reverse engineering.
- Enable AI-assisted business-rule discovery and documentation.
- Support mainframe modernization and migration experiments.
- Demonstrate batch scheduling, execution, checkpoint, restart and recovery.
- Provide realistic data lineage, application dependencies and interfaces.
- Enable functional comparisons between legacy and modern implementations.

### 1.2 Business domain
The system represents a large wealth-management and securities-processing institution supporting:
Retail and institutional clients. Financial advisors and advisor teams. Brokerage and investment accounts. Equities, fixed income and other securities. Trade execution and allocation. Settlement and custody. Portfolio and position management. Corporate actions. Cash management. Risk management. General ledger and accounting. Fees and advisor compensation. Reconciliation and reporting.

### 1.3 Design principles
- Mainframe remains the authoritative core financial processing platform.
- Java applications complement mainframe capabilities and provide modern user-facing and supporting services.
- Business processes must be connected across application boundaries.
- Data ownership must be clearly identified.
- Business rules must be represented in executable code and documented specifications.
- Batch execution must be realistic and operationally recoverable.
- All important processing must be traceable through business dates, run IDs and transaction identifiers.
- The system must support local execution on Windows.
- Synthetic data and illustrative implementation conventions must be clearly identified.
- Requirements must be elaborated application by application without changing the approved estate architecture.

## 2. Technology and Execution Environment
### 2.1 Mainframe reference environment
Use IBM z/OS and IBM Enterprise COBOL conventions as the reference architecture.
Technologies include: IBM Enterprise COBOL-style source. DB2 for z/OS-compatible SQL. VSAM KSDS. JCL and catalogued PROCs. CICS transactions and BMS maps. SORT utilities and control cards. Copybooks and DCLGENs. COBOL DB2 stored procedures. CA 7 scheduling samples. Sequential datasets and GDGs.

### 2.2 Local development environment
The development environment is Windows.
The local runtime must support: GnuCOBOL with IBM dialect compatibility where practical. Java and Spring Boot. Python-based orchestration. PostgreSQL or a DB2-compatible development database adapter. VSAM indexed-file simulation. Dataset and GDG simulation. Local filesystem-based interfaces. Windows batch launchers.
GnuCOBOL is a local compatibility and execution option. It must not be represented as IBM Enterprise COBOL.

### 2.3 Java technology stack
Java. Spring Boot. Spring Batch. Spring JDBC. JDBC and CallableStatement. REST APIs. Messaging and event integration. Relational database access. Object storage abstraction. Local filesystem adapter.

### 2.4 Engineering tools
The repository should be suitable for development using standard IDEs, Git, build tools and AI-assisted coding tools.

**[… v1.11 text not available verbatim here: approx. 28,227 characters covering the remaining sections, including the application estate and the 16 application groups, data ownership (§3.3), inventory targets, naming standards, dataset naming (§9.1), GDG lifecycle, backup/archival hierarchy, CA 7, CICS, stored procedures and the deployment profile for COBOL stored procedures, Java applications, interfaces, checkpoint/restart, reconciliation and the start of §26 …]**

## 26. Documentation (tail as received)
… responsibilities. Business processes. Application dependencies. Data dictionary. DB2 tables. Stored procedures. Copybooks. DCLGENs. VSAM datasets. JCL jobs. PROCs. CA 7 scheduling. CICS transactions. File interfaces. Dataset naming. GDG lifecycle. Backup and retention. Checkpoint and restart. Java services. APIs and events. Spring Batch workloads. Reconciliation. Windows runtime. Build and execution instructions.
Documentation must be sufficient for a developer or AI-assisted reverse-engineering process to understand the estate without relying on undocumented assumptions.

## 27. Licensing and Attribution
All sample artifacts must be branded as sample inventory from TerraFortuna Technologies Pvt. Ltd.
Use Apache License 2.0.
The root repository must contain: LICENSE. NOTICE. README.md. CONTRIBUTING.md. CODE_OF_CONDUCT.md. THIRD-PARTY-NOTICES. COPYRIGHT.
Commercial, individual and educational use is permitted subject to Apache License 2.0.
Retain applicable notices and identify modifications where required.
Do not introduce a requirement that downstream proprietary applications must be open sourced.

## 28. Implementation Principles and Acceptance Criteria
### 28.1 Implementation principles
Implement connected business functionality rather than isolated code samples. Maintain mainframe as the authority for core financial processing. Keep Java responsibilities complementary and clearly defined. Use realistic application dependencies and data flows. Maintain consistent naming standards. Preserve dataset and transaction lineage. Demonstrate realistic batch execution. Implement meaningful restart and recovery. Ensure every application has significant business data and VSAM coverage. Provide backup and restore for important persistent datasets. Keep JCL and PROC source authoritative for the mainframe batch model. Support local Windows execution through the runtime abstraction. Maintain application-level documentation and test coverage. Avoid generating filler components solely to meet inventory targets. Preserve all approved SRS requirements when producing subsequent versions.

### 28.2 Acceptance criteria
The WealthCore estate is accepted when: All application groups are represented. Mainframe core processing is implemented with meaningful business functionality. Java applications provide complementary capabilities. The inventory targets are achieved. DB2, VSAM, CICS, COBOL and JCL artifacts are connected. JCL and PROCs follow the prescribed naming conventions. GDG lifecycle and archival hierarchy work correctly. Each application has significant VSAM data and backup coverage. Backup and restore can be demonstrated. Checkpoint and restart preserve financial consistency. CA 7 samples represent the batch streams. Windows runtime executes the defined local jobs and streams. Java services integrate with mainframe processing. COBOL DB2 stored procedures can be invoked from Java. Mainframe and Java reconciliation produce comparable results. Advisor attribution and compensation are represented in the application estate. Documentation and tests cover the major business and technical capabilities. Licensing and attribution files are present.

### 28.3 Requirement preservation and version control
Every requirement in this SRS must be retained in subsequent consolidated versions unless explicitly approved for removal or replacement.
Each new version must: Start from the latest complete consolidated SRS. Incorporate new requirements into the appropriate sections. Preserve unrelated existing requirements. Update application inventories and target counts consistently. Maintain naming and architectural consistency. Include a change log. Validate that previous requirements have not been accidentally dropped.
New application-level elaboration may add detail without changing the approved enterprise architecture.

Document Version: 1.11 · Document Status: Consolidated baseline · Organization: TerraFortuna Technologies Pvt. Ltd. · License: Apache License 2.0
End of WealthCore SRS v1.11
