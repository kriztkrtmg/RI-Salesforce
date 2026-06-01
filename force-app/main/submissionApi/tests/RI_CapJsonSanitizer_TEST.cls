/**
 * @description Unit tests for RI_CapJsonSanitizer covering:
 *              - unknown top-level fields dropped
 *              - unknown nested-object fields dropped
 *              - unknown list-element fields dropped
 *              - known fields preserved (including reserved-key aliases)
 *              - free-form `underwriting` Map preserved untouched
 *              - non-object inputs short-circuit
 */
@IsTest
private class RI_CapJsonSanitizer_TEST {
    @IsTest
    static void unknownTopLevelFieldsDropped() {
        Map<String, Object> input = new Map<String, Object>{
            'submission' => new Map<String, Object>{ 'source' => 's', 'agentCode' => 'a' },
            'someBogusKey' => 'value',
            'anotherBogus' => new Map<String, Object>{ 'nested' => 1 }
        };

        RI_CapJsonSanitizer.SanitizationResult res = RI_CapJsonSanitizer.sanitize(input);

        System.assert(res.cleaned.containsKey('submission'), 'known key preserved');
        System.assert(!res.cleaned.containsKey('someBogusKey'), 'top-level unknown scalar dropped');
        System.assert(!res.cleaned.containsKey('anotherBogus'), 'top-level unknown object dropped');
        System.assertEquals(2, res.droppedFields.size());
        System.assert(res.droppedFields.contains('someBogusKey'));
        System.assert(res.droppedFields.contains('anotherBogus'));
    }

    @IsTest
    static void unknownNestedObjectFieldsDropped() {
        Map<String, Object> input = new Map<String, Object>{
            'account' => new Map<String, Object>{
                'type' => 'commercial',
                'firstName' => 'Maria',
                'lastName' => 'Alvarez',
                'somePhantomField' => 'ghost',
                'mailingAddress' => new Map<String, Object>{
                    'street' => '1820 Blake',
                    'city' => 'Denver',
                    'phantomAddressField' => 'oops'
                }
            }
        };

        RI_CapJsonSanitizer.SanitizationResult res = RI_CapJsonSanitizer.sanitize(input);

        Map<String, Object> account = (Map<String, Object>) res.cleaned.get('account');
        System.assertEquals('commercial', account.get('type'));
        System.assert(!account.containsKey('somePhantomField'));

        Map<String, Object> addr = (Map<String, Object>) account.get('mailingAddress');
        System.assertEquals('Denver', addr.get('city'));
        System.assert(!addr.containsKey('phantomAddressField'));

        System.assert(res.droppedFields.contains('account.somePhantomField'));
        System.assert(res.droppedFields.contains('account.mailingAddress.phantomAddressField'));
    }

    @IsTest
    static void unknownListElementFieldsDropped() {
        Map<String, Object> input = new Map<String, Object>{
            'policies' => new List<Object>{
                new Map<String, Object>{
                    'lineOfBusiness' => 'general_liability',
                    'department' => 'commercial',
                    'submittedBy' => 'ghost-field',
                    'vehicles' => new List<Object>{
                        new Map<String, Object>{
                            'vin' => '1FTBR1Y82PKA12345',
                            'garagingAddress' => new Map<String, Object>{ 'street' => 'X' }
                        }
                    }
                }
            }
        };

        RI_CapJsonSanitizer.SanitizationResult res = RI_CapJsonSanitizer.sanitize(input);

        List<Object> policies = (List<Object>) res.cleaned.get('policies');
        Map<String, Object> p0 = (Map<String, Object>) policies[0];
        System.assertEquals('general_liability', p0.get('lineOfBusiness'));
        System.assert(!p0.containsKey('submittedBy'), 'policy-level unknown dropped');

        List<Object> vehicles = (List<Object>) p0.get('vehicles');
        Map<String, Object> v0 = (Map<String, Object>) vehicles[0];
        System.assert(!v0.containsKey('garagingAddress'), 'list-element nested object unknown dropped');

        System.assert(res.droppedFields.contains('policies[0].submittedBy'));
        System.assert(res.droppedFields.contains('policies[0].vehicles[0].garagingAddress'));
    }

    @IsTest
    static void underwritingFreeFormIsPreserved() {
        // `underwriting` is Map<String,Object> on the DTO; sanitizer must NOT
        // strip its caller-supplied keys.
        Map<String, Object> input = new Map<String, Object>{
            'underwriting' => new Map<String, Object>{
                'priorLossOrClaim5yr' => true,
                'liquorPercentOfRevenue' => 22,
                'anyCustomKey' => 'preserved',
                'arbitrarilyNested' => new Map<String, Object>{ 'foo' => 'bar' }
            }
        };

        RI_CapJsonSanitizer.SanitizationResult res = RI_CapJsonSanitizer.sanitize(input);

        Map<String, Object> uw = (Map<String, Object>) res.cleaned.get('underwriting');
        System.assertEquals(4, uw.size(), 'all underwriting keys preserved');
        System.assertEquals(true, uw.get('priorLossOrClaim5yr'));
        System.assertEquals('preserved', uw.get('anyCustomKey'));
        System.assertEquals(0, res.droppedFields.size(), 'no drops inside free-form bucket');
    }

    @IsTest
    static void reservedKeyAliasesAcceptedOnBothForms() {
        // Wire form `currency` and reserved-rename form `currencyIso` are both allowlisted.
        Map<String, Object> input = new Map<String, Object>{
            'policies' => new List<Object>{
                new Map<String, Object>{
                    'premium' => new Map<String, Object>{ 'annual' => 4250, 'currency' => 'USD' },
                    'coverages' => new List<Object>{
                        new Map<String, Object>{ 'type' => 'damage_to_premises_rented', 'limit' => 300000 }
                    },
                    'property' => new Map<String, Object>{ 'use' => 'primary_residence', 'squareFeet' => 2200 }
                }
            }
        };

        RI_CapJsonSanitizer.SanitizationResult res = RI_CapJsonSanitizer.sanitize(input);

        List<Object> policies = (List<Object>) res.cleaned.get('policies');
        Map<String, Object> p0 = (Map<String, Object>) policies[0];
        Map<String, Object> prem = (Map<String, Object>) p0.get('premium');
        System.assertEquals('USD', prem.get('currency'), 'wire currency preserved');

        Map<String, Object> cov0 = (Map<String, Object>) ((List<Object>) p0.get('coverages'))[0];
        System.assertEquals(300000, cov0.get('limit'), 'wire limit preserved');

        Map<String, Object> prop = (Map<String, Object>) p0.get('property');
        System.assertEquals('primary_residence', prop.get('use'), 'wire use preserved');
    }

    @IsTest
    static void nullInputReturnsEmptyResult() {
        RI_CapJsonSanitizer.SanitizationResult res = RI_CapJsonSanitizer.sanitize(null);
        System.assertEquals(null, res.cleaned);
        System.assertEquals(0, res.droppedFields.size());
    }

    @IsTest
    static void contactsListElementsSanitized() {
        Map<String, Object> input = new Map<String, Object>{
            'contacts' => new List<Object>{
                new Map<String, Object>{
                    'firstName' => 'Maria',
                    'lastName' => 'Alvarez',
                    'email' => 'm@x.com',
                    'isPrimary' => true,
                    'role' => 'business_owner',
                    'phantomContactField' => 'oops',
                    'consent' => new Map<String, Object>{ 'allowEmail' => true, 'phantomConsentField' => 'nope' }
                }
            }
        };

        RI_CapJsonSanitizer.SanitizationResult res = RI_CapJsonSanitizer.sanitize(input);

        Map<String, Object> c0 = (Map<String, Object>) ((List<Object>) res.cleaned.get('contacts'))[0];
        System.assert(!c0.containsKey('phantomContactField'));
        Map<String, Object> consent = (Map<String, Object>) c0.get('consent');
        System.assert(!consent.containsKey('phantomConsentField'));

        System.assert(res.droppedFields.contains('contacts[0].phantomContactField'));
        System.assert(res.droppedFields.contains('contacts[0].consent.phantomConsentField'));
    }
}
