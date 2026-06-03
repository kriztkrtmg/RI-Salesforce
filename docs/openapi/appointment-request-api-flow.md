# Appointment Request API — Flow & Object Model

Companion to [appointment-request-api.md](./appointment-request-api.md).

---

## 1. Object model

```mermaid
erDiagram
    Account ||--o{ Request__c : "Agent__c"
    Account ||--o{ Request__c : "Carrier_Name__c"
    Request__c ||--|| Appointment__c : "auto-created by trigger"
    Account ||--o{ Appointment__c : "Agent__c"
    Account ||--o{ Appointment__c : "Carrier__c"
    Appointment__c ||--o{ Callback__c : "Target_Record_Id__c (polymorphic)"
    Callback__c }o--|| RI_CallbackTriggerConfig__mdt : "Event_Type__c"
    Callback__c }o--|| RNG_Partner_Secret__mdt : "Source__c → secret"

    Account {
        Id Id PK
        Text AH_User_Id__c "external Id for agent lookup"
        RecordType RecordTypeId "Agent | Carrier/Broker/Billing Company"
        Boolean Agent_Visibility__c
    }

    Request__c {
        Id Id PK
        Text Name "auto-number REQ-{0000}"
        Picklist Request_Type__c "Carrier Appointment"
        Picklist Request_Subtype__c "Appointment"
        Picklist Status__c "Open"
        Picklist Priority__c "Medium"
        Picklist Creation_Source__c "External API"
        Lookup Agent__c FK
        Lookup Carrier_Name__c FK
        MultiPicklist State_Applied_For__c
        MultiPicklist Target_LOB__c
        LongText Why_do_you_need_this_carrier__c
        Text Type_of_target_client__c
        Text Targeting_any_specific_area__c
        Number Expected_Policies_Bound_per_Month__c
        Text External_Request_Id__c "NEW idempotency key"
        Picklist Source__c "NEW Agency Height | Renegade"
    }

    Appointment__c {
        Id Id PK
        Text Name "auto-number APT-{0000}"
        Lookup Request__c FK "back-pointer"
        Lookup Agent__c FK
        Lookup Carrier__c FK
        Text State__c "verbatim multi-picklist string"
        Picklist Carrier_Appointment_Status__c "Initiated"
        DateTime Carrier_Appointment_Status_Date__c
        Date Due_Date__c
    }

    Callback__c {
        Id Id PK
        Text Name "auto-number CB-{00000}"
        Text Target_Object__c "Appointment__c"
        Text Target_Record_Id__c "polymorphic Id"
        Picklist Source__c
        Picklist Event_Type__c "appointment.status_changed"
        Text Trigger_Field__c "Carrier_Appointment_Status__c"
        URL Callback_URL__c
        Picklist Signature_Scheme__c "HMAC-SHA256 | Bearer | None"
        Text External_Reference_Id__c "partner correlation"
        Checkbox Active__c
        Picklist Status__c "Pending | Delivered | Failed"
        Number Failure_Count__c
        DateTime Last_Attempt_At__c
        DateTime Last_Delivered_At__c
        Text Last_Failure_Reason__c
    }

    RI_CallbackTriggerConfig__mdt {
        Text SObject "Appointment__c"
        Text Watched_Fields "Carrier_Appointment_Status__c"
        Text Event_Type "appointment.status_changed"
        Text Payload_Builder "RI_ApptCallbackPayloadBuilder"
    }

    RNG_Partner_Secret__mdt {
        Text Source "Agency Height"
        Text HMAC_Secret "stored encrypted"
        Text Host_Allowlist "callback URL hosts"
    }
```

> The `Callback__c` link to `Appointment__c` is a soft pointer
> (`Target_Object__c` + `Target_Record_Id__c` text pair) — Salesforce does
> not permit true polymorphic lookups on custom objects. The dispatcher
> queries by the composite key.

---

## 2. Create flow

Happy path for `POST /api/v1/markets/appointment-requests`:

```mermaid
sequenceDiagram
    autonumber
    participant AH as Partner (Agency Height)
    participant API as RI_AppointmentRequestAPI<br/>(@RestResource)
    participant V as RI_AppointmentRequestValidator
    participant S as RI_AppointmentRequestService
    participant DB as Salesforce DB
    participant Trg as RI_RequestTrigger →<br/>RI_Request.AfterInsert
    participant Env as RI_ApiResponseEnvelope

    AH->>API: POST body (incl. externalRequestId) + Bearer token
    API->>V: assertAuthorizedForSource(body.source, integrationUser)
    V-->>API: ok / 403 FORBIDDEN_SOURCE
    API->>V: validate body shape & enums
    V-->>API: ok / 400 BAD_REQUEST

    API->>S: resolveAgent(body.agentId)
    S->>DB: SOQL Account WHERE AH_User_Id__c = :agentId
    DB-->>S: Agent Account or null
    S-->>API: 404 AGENT_NOT_FOUND on null

    API->>S: resolveCarrier(body.carrierId)
    S->>DB: SOQL Account WHERE Id = :carrierId AND RecordType IN (...) AND Agent_Visibility__c = true
    DB-->>S: Carrier Account or null
    S-->>API: 404 CARRIER_NOT_FOUND on null

    API->>S: checkIdempotency(source, externalRequestId)
    S->>DB: SOQL Request__c WHERE External_Request_Id__c = :key AND Source__c = :source
    alt match found, same body
        S-->>API: existing record → 200 OK
        API-->>AH: 200 envelope (idempotent replay)
    else match found, different body
        S-->>API: conflict → 409 DUPLICATE_REQUEST
        API-->>AH: 409 envelope
    else no match
        S->>DB: INSERT Request__c (server-set defaults + body fields)
        DB->>Trg: after insert
        Trg->>DB: INSERT Appointment__c (companion record)
        DB-->>Trg: appointment Id
        Trg-->>DB: commit
        S->>DB: INSERT Callback__c {<br/>Target_Object__c='Appointment__c',<br/>Target_Record_Id__c=apptId,<br/>Event_Type__c='appointment.status_changed',<br/>Trigger_Field__c='Carrier_Appointment_Status__c',<br/>Callback_URL__c=body.statusCallbackUrl}
        S->>DB: SOQL re-read Request__c + Appointment__c
        DB-->>S: hydrated records
        S->>Env: build response payload
        Env-->>API: 201 envelope
        API-->>AH: 201 Created
    end
```

---

## 3. Status callback flow

Fires every time `Appointment__c.Carrier_Appointment_Status__c` changes,
regardless of source (back-office UI, batch, flow, API):

```mermaid
sequenceDiagram
    autonumber
    participant Src as Status change source<br/>(back-office UI, batch, flow)
    participant DB as Salesforce DB
    participant ATrg as RI_AppointmentTrigger<br/>(after update)
    participant Disp as RI_CallbackDispatcher
    participant Mdt as RI_CallbackTriggerConfig__mdt
    participant Q as Queueable<br/>(RI_CallbackDeliveryJob)
    participant HTTP as RI_HttpCalloutUtility
    participant Partner as Partner endpoint

    Src->>DB: UPDATE Appointment__c SET Carrier_Appointment_Status__c = 'Approved'
    DB->>ATrg: after update (oldMap, newMap)
    ATrg->>Disp: dispatch(changedRecords)
    Disp->>Mdt: read config for SObject='Appointment__c'
    Mdt-->>Disp: Watched_Fields, Event_Type, Payload_Builder
    Disp->>Disp: filter records where any Watched_Field changed
    Disp->>DB: SOQL Callback__c WHERE<br/>Target_Object__c='Appointment__c'<br/>AND Target_Record_Id__c IN :changedIds<br/>AND Active__c = true<br/>AND Event_Type__c = 'appointment.status_changed'
    DB-->>Disp: subscriptions
    Disp->>Q: System.enqueueJob(payload, callbackId)
    Q->>Q: build payload via Payload_Builder class
    Q->>HTTP: POST Callback_URL__c<br/>X-Renegade-Signature: HMAC-SHA256(body, partner secret)
    HTTP->>Partner: POST /webhooks/appointment-status

    alt 2xx
        Partner-->>HTTP: 200 OK
        HTTP-->>Q: success
        Q->>DB: UPDATE Callback__c SET Status__c='Delivered',<br/>Last_Delivered_At__c=now, Failure_Count__c=0
    else non-2xx / timeout
        Partner-->>HTTP: 5xx or no response
        HTTP-->>Q: failure
        Q->>DB: UPDATE Callback__c SET Failure_Count__c++,<br/>Last_Failure_Reason__c=..., Last_Attempt_At__c=now
        alt Failure_Count__c < 3
            Q->>Q: re-enqueue with backoff (5s, 25s, 125s)
        else Failure_Count__c ≥ 3
            Q->>DB: UPDATE Callback__c SET Status__c='Failed'
            Q->>DB: INSERT RI_Log__c (error details)
        end
    end
```
---

## 4. Component overview

```mermaid
flowchart LR
    subgraph REST ["force-app/main/restApis/appointmentRequestsApi/"]
        API["RI_AppointmentRequestAPI\n@RestResource"]
        DTO["RI_AppointmentRequestCreateDTO\nRI_AppointmentRequestResponseDTO"]
        SVC["RI_AppointmentRequestService"]
        VAL["RI_AppointmentRequestValidator"]
        IDEM["RI_ApptRequestIdempotencyService"]
    end

    subgraph SHARED ["force-app/main/restApis/marketsApi/ (reused)"]
        ENV["RI_ApiResponseEnvelope"]
        ERR["RI_ApiErrorCode"]
        AUTH["RI_ApiRequestValidator\nassertAuthorizedForSource"]
    end

    subgraph CB ["force-app/main/callbackFramework/ (NEW)"]
        OBJ["Callback__c"]
        CFG["RI_CallbackTriggerConfig__mdt"]
        DISP["RI_CallbackDispatcher"]
        JOB["RI_CallbackDeliveryJob\nQueueable"]
        BUILD["RI_ApptCallbackPayloadBuilder"]
    end

    subgraph EXIST ["existing infrastructure"]
        TRG["RI_RequestTrigger\nRI_Request.AfterInsert"]
        ATRG["RI_AppointmentTrigger\nafter update"]
        REQ["Request__c"]
        APPT["Appointment__c"]
        HTTP["RI_HttpCalloutUtility"]
        LOG["RI_Log__c"]
    end

    API --> DTO
    API --> AUTH
    API --> VAL
    API --> SVC
    API --> ENV
    API --> ERR
    SVC --> IDEM
    SVC --> REQ
    REQ --> TRG
    TRG --> APPT
    SVC --> OBJ

    APPT --> ATRG
    ATRG --> DISP
    DISP --> CFG
    DISP --> OBJ
    DISP --> JOB
    JOB --> BUILD
    JOB --> HTTP
    JOB --> LOG
    HTTP -.->|HTTPS POST| EXT[(Partner endpoint)]

    classDef restStyle stroke:#818cf8,fill:#eef2ff
    classDef sharedStyle stroke:#2dd4bf,fill:#f0fdfa
    classDef cbStyle stroke:#a78bfa,fill:#f5f3ff
    classDef existStyle stroke:#fb923c,fill:#fff7ed
    classDef extStyle stroke:#f87171,fill:#fef2f2

    class API,DTO,SVC,VAL,IDEM restStyle
    class ENV,ERR,AUTH sharedStyle
    class OBJ,CFG,DISP,JOB,BUILD cbStyle
    class TRG,ATRG,REQ,APPT,HTTP,LOG existStyle
    class EXT extStyle
```

---

## 5. Field-by-field map (request body → DB)

| Body field | Persisted on | Notes |
| --- | --- | --- |
| `source` | `Request__c.Source__c` *(new)*; `Callback__c.Source__c` | Drives auth + secret lookup. |
| `agentId` | `Request__c.Agent__c` | Resolved from `Account.AH_User_Id__c`. |
| `carrierId` | `Request__c.Carrier_Name__c` | Validated against Carrier record types + `Agent_Visibility__c`. |
| `statesAppliedFor` | `Request__c.State_Applied_For__c` | Multi-picklist; copied verbatim to `Appointment__c.State__c`. |
| `targetLOBs` | `Request__c.Target_LOB__c` | From `VRNA__Policy_Type` picklist. |
| `whyDoYouNeedThisCarrier` | `Request__c.Why_do_you_need_this_carrier__c` | |
| `typeOfTargetClient` | `Request__c.Type_of_target_client__c` | |
| `targetingSpecificAreas` | `Request__c.Targeting_any_specific_area__c` | |
| `expectedPoliciesBoundPerMonth` | `Request__c.Expected_Policies_Bound_per_Month__c` | |
| `statusCallbackUrl` | `Callback__c.Callback_URL__c` | Stored on the `Callback__c` record (not `Request__c`). |
| `externalRequestId` | `Request__c.External_Request_Id__c` *(new)*; `Callback__c.External_Reference_Id__c` | Idempotency + correlation. |
| *(server-set)* | `Request__c.Request_Type__c = 'Carrier Appointment'` | |
| *(server-set)* | `Request__c.Request_Subtype__c = 'Appointment'` | |
| *(server-set)* | `Request__c.Priority__c = 'Medium'` | |
| *(server-set)* | `Request__c.Carrier_Appointment_Status__c = 'Not Started'` | |
| *(server-set)* | `Request__c.Creation_Source__c = 'External API'` | |
| *(trigger-copied)* | `Appointment__c.*` | See §3 of the main spec for the field-copy map. |
