# Implementation handoff

## Amaç

`mobile-generator` tarafından kullanılacak implementation handoff dokümanında aşağıdaki bilgiler bulunmalı.

## Handoff formatı

```markdown
# Implementation Handoff — F-XXX-01

## Feature ID
F-XXX-01

## Approved Requirements
- US-XXX-001: Kabul kriteri 1
- US-XXX-002: Kabul kriteri 2

## Architecture Decision
- ADR-NNNN: Mimari karar

## Implementation Scope
- Yapılacaklar listesi

## Out of Scope
- Yapılmayacaklar listesi

## Allowed Modules
- Core, App

## Affected Files
- path/to/file1.swift
- path/to/file2.swift

## Component Responsibilities
- Component 1: sorumluluk
- Component 2: sorumluluk

## Interface Contracts
- Protocol 1: metodlar
- Protocol 2: metodlar

## Data Models
- Model 1: alanlar
- Model 2: alanlar

## State Transitions
- State 1 → State 2 (trigger, guard)

## API Dependencies
- Endpoint 1
- Endpoint 2

## Security Guards
- Guard 1
- Guard 2

## Error Handling Rules
- Error 1 → Handling 1
- Error 2 → Handling 2

## Concurrency Rules
- Rule 1
- Rule 2

## Performance Constraints
- Constraint 1
- Constraint 2

## Testability Requirements
- Test 1
- Test 2

## Implementation Order
1. Adım 1
2. Adım 2
3. Adım 3

## Build Validation Requirements
- Build başarılı
- Testler geçiyor

## Acceptance Criteria
- AC-XXX-01
- AC-XXX-02

## Open Decisions
- [KARAR-AÇIK-XXX-01]

## Known Risks
- Risk 1
- Risk 2
```

## Kurallar

- Onaylanmamış veya doğrulanmamış kararları doğrudan geliştirme talimatına dönüştürme.
- Her handoff için build validation gereksinimleri tanımla.
- Implementation order belirle.
- Security guard'ları belirt.
- Concurrency kurallarını belirt.
- Testability gereksinimlerini belirt.