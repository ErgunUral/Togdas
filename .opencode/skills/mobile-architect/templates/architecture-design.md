# Architecture Design

**Tarih:** YYYY-MM-DD  
**Proje:** Proje adı  
**Çalışma modu:** DESIGN / FEATURE-DESIGN / MODULARIZE

## Özet

- Mimari yaklaşım: MVVM / Clean / Modular
- Modül sayısı: N
- Bağımlılık yönü: App → Core

## Modül tasarımı

| Modül | Responsibility | Public Interface | Dependencies |
|---|---|---|---|
| Core | İş kuralları | Protocols | Foundation |
| App | UI | Views | Core |

## Component tasarımı

| Component | Responsibility | Interface | Dependencies |
|---|---|---|---|

## State management

| State | Owner | Transition | Test |
|---|---|---|---|

## Navigation flow

```mermaid
graph TD
    Home --> Detail
    Home --> Settings
```

## Data flow

```mermaid
graph LR
    View --> ViewModel --> Repository --> DataSource
```

## Security boundaries

| Boundary | Açıklama |
|---|---|

## Açık kararlar

- [KARAR-AÇIK-01] Açıklama