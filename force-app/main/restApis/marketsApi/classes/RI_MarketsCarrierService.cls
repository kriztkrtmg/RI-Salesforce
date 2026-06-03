/**
 * @description Data-access + filter layer for the Markets REST API.
 *
 * Three public entry points mirroring the three endpoints:
 *   listCarriers   — paginated `CarrierSummary` list. With scope='available'
 *                    (default), every carrier having ≥1 active appetite under
 *                    the requested source. With scope='mine', that set
 *                    additionally intersected with carriers the resolved
 *                    agent has ≥1 `Appointment__c` row against.
 *   getCarrier     — single `Carrier` with full source-scoped appetite footprint.
 *                    Returns null when no carrier is visible (endpoint maps to 404).
 *   searchCarriers — filtered `CarrierSummary` list, no pagination. With
 *                    scope='mine', the match set is intersected with carriers
 *                    the resolved agent has an `Appointment__c` against; a
 *                    blank/unresolved agent under scope='mine' is a 400 (search
 *                    diverges from list here, where it would be an empty page).
 *
 * Source / status floor: every appetite query adds
 *   `Source__c = :source AND Appointment_Status__c = 'Active'`.
 *
 * NAICS: implemented in Apex (exact-match against the comma-separated
 * `Eligible_NAICS__c`). Other filters live in SOQL.
 *
 * Agent join: optional for scope='available' (enrichment only), effectively
 * required for scope='mine' (filter). `agentId` resolves to an Account Id via
 * `Account.AH_User_Id__c`; if it resolves, `Appointment__c` rows for (agent,
 * carriers) are loaded and exposed via the transformer. If it does not
 * resolve under scope='available', the `appointments[]` key is silently
 * omitted. Under scope='mine', an unresolved agent short-circuits to an
 * empty page (total=0) — never a 4xx — so the UI's "My Carriers" tab renders
 * a clean empty state.
 */
public with sharing class RI_MarketsCarrierService {
    private static final String ACTIVE_STATUS = 'Active';
    private static final String SCOPE_MINE = RI_ApiRequestValidator.SCOPE_MINE;

    /**
     * @description No-text-filter convenience overload. Delegates to the 5-arg `listCarriers`
     *              with a null `searchText` (no Name/Tags filtering applied).
     * @param source   Validated source ('Renegade' | 'Agency Height').
     * @param agentId  Optional external agent Id (`Account.AH_User_Id__c`).
     * @param scope    Canonical lowercase scope ('available' | 'mine').
     * @param page     Clamped offset/size envelope from `RI_PageRequest`.
     * @return         Carrier page, unfiltered by text.
     */
    public static RI_MarketsCarrierDTO.CarrierListPage listCarriers(
        String source,
        String agentId,
        String scope,
        RI_PageRequest page
    ) {
        return listCarriers(source, agentId, scope, null, page);
    }

    /**
     * @description Return one page of the carrier directory. See the class header for the
     *              scope semantics and the source/status floor applied to every query.
     * @param source      Validated source ('Renegade' | 'Agency Height'). Scopes every appetite query.
     * @param agentId     Optional external agent Id (`Account.AH_User_Id__c`). Drives appointment
     *                    enrichment in either scope and the set filter when scope='mine'.
     * @param scope       Canonical lowercase scope ('available' | 'mine') from `validateScope`.
     * @param searchText  Optional free-text filter; when non-blank, only carriers whose Name or
     *                    Tags contain the term (case-insensitive) are returned. Blank/null = no filter.
     * @param page        Clamped offset/size envelope from `RI_PageRequest`.
     * @return            Carrier page with `total`/`hasMore` reflecting the scope and text filter.
     */
    public static RI_MarketsCarrierDTO.CarrierListPage listCarriers(
        String source,
        String agentId,
        String scope,
        String searchText,
        RI_PageRequest page
    ) {
        Logger.debug(
            'listCarriers: source=' +
                source +
                ', scope=' +
                scope +
                ', agentId=' +
                agentId +
                ', offset=' +
                page.offset +
                ', size=' +
                page.size
        );
        Id agentAccountId = resolveAgentAccountId(agentId);
        Boolean mineScope = (scope == SCOPE_MINE);
        String searchPattern = toLikePattern(searchText);

        if (mineScope && agentAccountId == null) {
            Logger.info('listCarriers scope=mine with unresolved agentId "' + agentId + '"; returning empty page');
            return emptyPage(page);
        }

        Integer total;
        List<Account> accounts;

        if (mineScope) {
            total = [
                SELECT COUNT()
                FROM Account
                WHERE
                    Id IN (
                        SELECT Carrier__c
                        FROM Carrier_Attribute__c
                        WHERE Source__c = :source AND Appointment_Status__c = :ACTIVE_STATUS
                    )
                    AND Id IN (SELECT Carrier__c FROM Appointment__c WHERE Agent__c = :agentAccountId)
                    AND (Name LIKE :searchPattern
                    OR Tags__c LIKE :searchPattern)
            ];

            accounts = [
                SELECT
                    Id,
                    Name,
                    Logo_URL__c,
                    Regulation__c,
                    AH_Appointment_Type__c,
                    AMBest_Rating__c,
                    Carrier_Portal_URL__c,
                    Tags__c
                FROM Account
                WHERE
                    Id IN (
                        SELECT Carrier__c
                        FROM Carrier_Attribute__c
                        WHERE Source__c = :source AND Appointment_Status__c = :ACTIVE_STATUS
                    )
                    AND Id IN (SELECT Carrier__c FROM Appointment__c WHERE Agent__c = :agentAccountId)
                    AND (Name LIKE :searchPattern
                    OR Tags__c LIKE :searchPattern)
                ORDER BY Name
                LIMIT :page.size
                OFFSET :page.offset
            ];
        } else {
            total = [
                SELECT COUNT()
                FROM Account
                WHERE
                    Id IN (
                        SELECT Carrier__c
                        FROM Carrier_Attribute__c
                        WHERE Source__c = :source AND Appointment_Status__c = :ACTIVE_STATUS
                    )
                    AND (Name LIKE :searchPattern
                    OR Tags__c LIKE :searchPattern)
            ];

            accounts = [
                SELECT
                    Id,
                    Name,
                    Logo_URL__c,
                    Regulation__c,
                    AH_Appointment_Type__c,
                    AMBest_Rating__c,
                    Carrier_Portal_URL__c,
                    Tags__c
                FROM Account
                WHERE
                    Id IN (
                        SELECT Carrier__c
                        FROM Carrier_Attribute__c
                        WHERE Source__c = :source AND Appointment_Status__c = :ACTIVE_STATUS
                    )
                    AND (Name LIKE :searchPattern
                    OR Tags__c LIKE :searchPattern)
                ORDER BY Name
                LIMIT :page.size
                OFFSET :page.offset
            ];
        }

        Set<Id> carrierIds = new Set<Id>();
        for (Account a : accounts) {
            carrierIds.add(a.Id);
        }

        Map<Id, List<Appointment__c>> appointmentsByCarrier = fetchCarrierAppointments(agentAccountId, carrierIds);

        RI_MarketsCarrierDTO.CarrierListPage result = new RI_MarketsCarrierDTO.CarrierListPage();
        result.carriers = new List<RI_MarketsCarrierDTO.CarrierSummary>();
        for (Account acct : accounts) {
            result.carriers.add(
                RI_MarketsCarrierTransformer.toCarrierSummary(acct, appointmentsByCarrier.get(acct.Id))
            );
        }

        RI_MarketsCarrierDTO.PageInfo info = new RI_MarketsCarrierDTO.PageInfo();
        info.offset = page.offset;
        info.size = page.size;
        info.total = total;
        info.count = result.carriers.size();
        info.hasMore = (page.offset + result.carriers.size()) < total;
        result.pageInfo = info;

        Logger.debug('listCarriers built page: count=' + info.count + ', total=' + info.total);
        return result;
    }

    private static RI_MarketsCarrierDTO.CarrierListPage emptyPage(RI_PageRequest page) {
        RI_MarketsCarrierDTO.CarrierListPage result = new RI_MarketsCarrierDTO.CarrierListPage();
        result.carriers = new List<RI_MarketsCarrierDTO.CarrierSummary>();
        RI_MarketsCarrierDTO.PageInfo info = new RI_MarketsCarrierDTO.PageInfo();
        info.offset = page.offset;
        info.size = page.size;
        info.total = 0;
        info.count = 0;
        info.hasMore = false;
        result.pageInfo = info;
        return result;
    }

    /**
     * @description Load a single carrier's full source-scoped appetite footprint plus optional
     *              agent appointments. Source segregation is enforced at the detail layer: a
     *              carrier with no active appetites under the requested source returns null
     *              (endpoint maps to 404), even if the carrier exists under another source.
     * @param carrierId  Validated `Account` Id from `validateCarrierId`.
     * @param source     Validated source ('Renegade' | 'Agency Height').
     * @param agentId    Optional external agent Id; drives appointment enrichment only.
     * @return           Populated DTO, or null when the carrier has no active appetite footprint
     *                   under the source.
     */
    public static RI_MarketsCarrierDTO.Carrier getCarrier(Id carrierId, String source, String agentId) {
        Logger.debug('getCarrier: carrierId=' + carrierId + ', source=' + source + ', agentId=' + agentId);
        List<Carrier_Attribute__c> appetites = [
            SELECT
                Id,
                State__c,
                Appointed_LOBs__c,
                Sub_LOBs__c,
                Regulation__c,
                Tags__c,
                Commission_Percent__c,
                Eligible_NAICS__c,
                Turnaround_Time__c,
                Min_Years_In_Business__c,
                Last_Reviewed__c,
                Appointment_Status__c
            FROM Carrier_Attribute__c
            WHERE Carrier__c = :carrierId AND Source__c = :source AND Appointment_Status__c = :ACTIVE_STATUS
            ORDER BY State__c, Appointed_LOBs__c
        ];
        if (appetites.isEmpty()) {
            // Either the carrier doesn't exist or has no active footprint for this source.
            // Both collapse to 404 from the endpoint's perspective (source segregation).
            Logger.info(
                'getCarrier: no active appetite footprint for carrier ' + carrierId + ' under source ' + source
            );
            return null;
        }
        Logger.debug('getCarrier: ' + appetites.size() + ' active appetite row(s) found for carrier ' + carrierId);

        List<Account> accounts = [
            SELECT
                Id,
                Name,
                Logo_URL__c,
                Regulation__c,
                AH_Appointment_Type__c,
                AMBest_Rating__c,
                Carrier_Portal_URL__c,
                Tags__c
            FROM Account
            WHERE Id = :carrierId
            LIMIT 1
        ];
        if (accounts.isEmpty()) {
            return null;
        }

        Map<Id, List<Appointment__c>> appointmentsByCarrier = fetchCarrierAppointments(
            resolveAgentAccountId(agentId),
            new Set<Id>{ carrierId }
        );

        return RI_MarketsCarrierTransformer.toCarrier(accounts[0], appetites, appointmentsByCarrier.get(carrierId));
    }

    /**
     * @description Filtered carrier search. Returns all matching carriers in a single response
     *              (no pagination, per AHP-55 v5.0.0). SOQL filters: source, state, lob,
     *              regulation, appointmentType, amBest. Apex filter (post-query): naics
     *              (exact match via `RI_NaicsMatcher`). When `scope='mine'`, the candidate set
     *              is additionally restricted to carriers the resolved agent holds an
     *              `Appointment__c` against. When `searchText` is supplied, the matched carriers
     *              are further filtered to those whose Name or Tags contain the term.
     * @param req  Parsed search request DTO. `source` is required; `scope` has been normalized
     *             ('available'|'mine'); all other fields are optional filters already validated
     *             by the endpoint.
     * @return     Search result wrapper. Empty `carriers` list when no candidate matches.
     * @throws RI_ApiRequestValidator.ValidationException  HTTP 400 when `scope='mine'` but
     *              `agentId` is blank or resolves to no Account.
     */
    public static RI_MarketsCarrierDTO.CarrierSearchResult searchCarriers(RI_MarketsSearchRequestDTO req) {
        Logger.debug('searchCarriers: source=' + req.source + ', scope=' + req.scope + ', agentId=' + req.agentId);
        Boolean mineScope = (req.scope == SCOPE_MINE);
        Id agentAccountId = resolveAgentAccountId(req.agentId);
        if (mineScope && agentAccountId == null) {
            Logger.warn('searchCarriers scope=mine with unresolved agentId "' + req.agentId + '"; rejecting with 400');
            throw new RI_ApiRequestValidator.ValidationException(
                RI_ApiErrorCode.BAD_REQUEST,
                'A resolvable agentId is required when scope=mine'
            );
        }

        List<Carrier_Attribute__c> candidates = querySearchCandidates(req, mineScope ? agentAccountId : null);
        Logger.debug('searchCarriers: ' + candidates.size() + ' candidate appetite row(s) before NAICS filter');

        Set<Id> matchedCarrierIds = new Set<Id>();
        Boolean hasNaicsFilter = String.isNotBlank(req.naics);
        for (Carrier_Attribute__c row : candidates) {
            if (hasNaicsFilter && !RI_NaicsMatcher.matches(row.Eligible_NAICS__c, req.naics)) {
                continue;
            }
            matchedCarrierIds.add(row.Carrier__c);
        }

        RI_MarketsCarrierDTO.CarrierSearchResult result = new RI_MarketsCarrierDTO.CarrierSearchResult();
        result.carriers = new List<RI_MarketsCarrierDTO.CarrierSummary>();
        if (matchedCarrierIds.isEmpty()) {
            Logger.info('searchCarriers: no carriers matched the supplied filters');
            return result;
        }
        Logger.debug('searchCarriers: ' + matchedCarrierIds.size() + ' carrier(s) matched after NAICS filter');

        String searchPattern = toLikePattern(req.searchText);
        List<Account> accounts = [
            SELECT
                Id,
                Name,
                Logo_URL__c,
                Regulation__c,
                AH_Appointment_Type__c,
                AMBest_Rating__c,
                Carrier_Portal_URL__c,
                Tags__c
            FROM Account
            WHERE Id IN :matchedCarrierIds AND (Name LIKE :searchPattern OR Tags__c LIKE :searchPattern)
            ORDER BY Name
        ];

        Map<Id, List<Appointment__c>> appointmentsByCarrier = fetchCarrierAppointments(
            agentAccountId,
            matchedCarrierIds
        );

        for (Account acct : accounts) {
            result.carriers.add(
                RI_MarketsCarrierTransformer.toCarrierSummary(acct, appointmentsByCarrier.get(acct.Id))
            );
        }
        return result;
    }

    /**
     * @description Dynamic SOQL builder for the search endpoint. Every clause uses bind
     *              variables (no string interpolation of caller input).
     * @param req             Search request carrying the source, state, lob, regulation,
     *                        appointmentType, and amBest filters.
     * @param agentAccountId  When non-null (scope='mine'), restrict candidates to carriers
     *                        the agent holds an `Appointment__c` against. null = no restriction.
     * @return     Matching `Carrier_Attribute__c` rows (active appetites only) to feed into post-query filtering.
     */
    private static List<Carrier_Attribute__c> querySearchCandidates(RI_MarketsSearchRequestDTO req, Id agentAccountId) {
        String source = req.source;
        String stateCode = req.state;
        List<String> lobs = req.lob;
        String regulation = req.regulation;
        String appointmentType = req.appointmentType;
        List<String> amBest = req.amBest;
        String activeStatus = ACTIVE_STATUS;

        List<String> whereClauses = new List<String>{ 'Source__c = :source', 'Appointment_Status__c = :activeStatus' };

        if (String.isNotBlank(stateCode)) {
            whereClauses.add('State__c = :stateCode');
        }
        if (lobs != null && !lobs.isEmpty()) {
            whereClauses.add('Appointed_LOBs__c IN :lobs');
        }
        if (String.isNotBlank(regulation)) {
            whereClauses.add('Regulation__c INCLUDES (:regulation)');
        }
        if (String.isNotBlank(appointmentType)) {
            whereClauses.add('Carrier__r.AH_Appointment_Type__c = :appointmentType');
        }
        if (amBest != null && !amBest.isEmpty()) {
            whereClauses.add('Carrier__r.AMBest_Rating__c IN :amBest');
        }
        if (agentAccountId != null) {
            whereClauses.add('Carrier__c IN (SELECT Carrier__c FROM Appointment__c WHERE Agent__c = :agentAccountId)');
        }

        String soql =
            'SELECT Id, Carrier__c, Eligible_NAICS__c ' +
            'FROM Carrier_Attribute__c ' +
            'WHERE ' +
            String.join(whereClauses, ' AND ');

        Logger.debug('searchCarriers candidate SOQL: ' + soql);
        return Database.query(soql);
    }

    /**
     * @description Build a case-insensitive "contains" LIKE pattern for the optional searchText
     *              filter. Blank input yields '%' — a no-op pattern that matches every row via the
     *              always-present `Name` field, so callers can bind it unconditionally without a
     *              branch. Always bound as a SOQL variable (never string-concatenated), so the term
     *              is injection-safe; any '%'/'_' the caller types act as SOQL wildcards.
     * @param searchText  Normalized free-text term (already trimmed by the validator); blank → '%'.
     * @return            '%<term>%' when a term is supplied, else '%'.
     */
    private static String toLikePattern(String searchText) {
        if (String.isBlank(searchText)) {
            return '%';
        }
        return '%' + searchText.trim() + '%';
    }

    /**
     * @description Resolve the external agent identifier to a Salesforce Account Id.
     *              Returns null when the param is blank OR no Account matches — both
     *              cases collapse to "no agent data" and cause the endpoint to omit
     *              appointments[] from the response.
     * @param externalId  External agent identifier (e.g. `AH_User_Id__c`); blank → null.
     * @return            Matching Account Id, or null when blank input / no match.
     */
    @TestVisible
    private static Id resolveAgentAccountId(String externalId) {
        if (String.isBlank(externalId)) {
            return null;
        }
        for (Account a : [SELECT Id FROM Account WHERE AH_User_Id__c = :externalId LIMIT 1]) {
            return a.Id;
        }
        return null;
    }

    /**
     * @description Loads Appointment__c rows for the (agent, page-of-carriers) pair and
     *              groups them by Carrier__c. Returns an empty map when there is no
     *              resolved agent or no carriers — callers can safely .get(carrierId) and
     *              get null, which the transformer treats as "no appointments".
     * @param agentAccountId  Resolved agent Account Id; null/blank short-circuits to an empty map.
     * @param carrierIds      Carrier Account Ids for the current page; null/empty short-circuits.
     * @return                Map of Carrier Id → list of Appointment__c rows for that carrier.
     */
    @TestVisible
    private static Map<Id, List<Appointment__c>> fetchCarrierAppointments(Id agentAccountId, Set<Id> carrierIds) {
        Map<Id, List<Appointment__c>> result = new Map<Id, List<Appointment__c>>();
        if (agentAccountId == null || carrierIds == null || carrierIds.isEmpty()) {
            return result;
        }
        for (Appointment__c appt : [
            SELECT Id, Agent__c, Carrier__c, State__c, Carrier_Appointment_Status__c
            FROM Appointment__c
            WHERE Agent__c = :agentAccountId AND Carrier__c IN :carrierIds
        ]) {
            if (!result.containsKey(appt.Carrier__c)) {
                result.put(appt.Carrier__c, new List<Appointment__c>());
            }
            result.get(appt.Carrier__c).add(appt);
        }
        return result;
    }
}
