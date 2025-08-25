/**
 * @description Configuration class for Briza API integration
 * @author Christopher Thokar
 */
public class RI_BrizaConfig {
    /**
     * @description Maps Salesforce policy types to Briza API policy type codes
     * Used to translate between internal policy type names and the codes expected by Briza API
     */
    public static final Map<String, String> POLICY_TYPE_MAPPING = new Map<String, String>{
        'Business Owners' => 'bop',
        'General Liability' => 'gl',
        'Worker\'s Compensation' => 'wc',
        'Miscellaneous Professional Liability' => 'eo',
        'Commercial Cyber And Privacy Liability' => 'cyber'
    };

    /**
     * @description Maps Briza credential keys to their corresponding parameters
     * Used to determine which parameters are required for each credential type to create / update a credential in Briza
     */
    public static final Map<String, List<Map<String, String>>> CREDENTIAL_KEYS = new Map<String, List<Map<String, String>>>{
        'amtrust' => new List<Map<String, String>>{
            new Map<String, String>{
                'Username' => 'username',
                'Required' => 'true',
                'Description' => 'Username for the Amtrust website.'
            },
            new Map<String, String>{
                'Password' => 'password',
                'Required' => 'true',
                'Description' => 'Password for the Amtrust website.'
            },
            new Map<String, String>{
                'Agent Contact ID' => 'agentContactId',
                'Required' => 'true',
                'Description' => 'The contact ID of the agent.'
            },
            new Map<String, String>{
                'Agent Contact Name' => 'agentContactName',
                'Required' => 'true',
                'Description' => 'The contact name of the agent.'
            }
        },
        'btis-clearspring' => new List<Map<String, String>>{
            new Map<String, String>{
                'Client ID' => 'clientId',
                'Required' => 'true',
                'Description' => 'The client ID of the agent registered with BTIS.'
            },
            new Map<String, String>{
                'Client Secret' => 'clientSecret',
                'Required' => 'true',
                'Description' => 'The client secret of the agent registered with BTIS.'
            }
        },
        'btis-cna' => new List<Map<String, String>>{
            new Map<String, String>{
                'Client ID' => 'clientId',
                'Required' => 'true',
                'Description' => 'The client ID of the agent registered with BTIS.'
            },
            new Map<String, String>{
                'Client Secret' => 'clientSecret',
                'Required' => 'true',
                'Description' => 'The client secret of the agent registered with BTIS.'
            }
        },
        'chubb' => new List<Map<String, String>>{
            new Map<String, String>{
                'App ID' => 'appId',
                'Required' => 'true',
                'Description' => 'App ID you received from Chubb.'
            },
            new Map<String, String>{
                'App Key' => 'appKey',
                'Required' => 'true',
                'Description' => 'App Key you received from Chubb.'
            },
            new Map<String, String>{
                'Producer Code' => 'producerCode',
                'Required' => 'false',
                'Description' => 'Producer ID code you received from Chubb.'
            },
            new Map<String, String>{
                'Contract Number' => 'contractNumber',
                'Required' => 'false',
                'Description' => 'Contract number you received from Chubb.'
            }
        },
        'coalition' => new List<Map<String, String>>{
            new Map<String, String>{
                'Username' => 'username',
                'Required' => 'true',
                'Description' => 'Username for the Coalition website.'
            },
            new Map<String, String>{
                'Password' => 'password',
                'Required' => 'true',
                'Description' => 'Password for the Coalition website.'
            }
        },
        'coterie' => new List<Map<String, String>>{
            new Map<String, String>{
                'Agency External ID' => 'agencyExternalId',
                'Required' => 'true',
                'Description' => 'External ID of the agency.'
            },
            new Map<String, String>{
                'Publishable Key (UUID format)' => 'publishableKey',
                'Required' => 'true',
                'Description' => 'A publishable key (in UUID format) provided by Coterie when an agency registers with them.'
            },
            new Map<String, String>{
                'Secret Key' => 'secretKey',
                'Required' => 'false',
                'Description' => 'The secret key that Coterie generated for an agency.'
            }
        },
        'hiscox' => new List<Map<String, String>>{
            new Map<String, String>{
                'Producer Client' => 'producerClient',
                'Required' => 'true',
                'Description' => 'The producer client that Hiscox assigns.'
            }
        },
        'markel' => new List<Map<String, String>>{
            new Map<String, String>{
                'Portal Username' => 'portalUsername',
                'Required' => 'true',
                'Description' => 'Username to Markel\'s portal, which Markel provides in the licensingAgentUsername field.'
            },
            new Map<String, String>{
                'Agency ID' => 'agencyId',
                'Required' => 'true',
                'Description' => 'The agency ID.'
            },
            new Map<String, String>{
                'API Key' => 'apiKey',
                'Required' => 'true',
                'Description' => 'API key obtained from Markel.'
            }
        },
        'next' => new List<Map<String, String>>{
            new Map<String, String>{
                'Agent Email Address' => 'agentEmailAddress',
                'Required' => 'true',
                'Description' => 'The email of the appointed agent with Next.'
            },
            new Map<String, String>{
                'App Key' => 'appKey',
                'Required' => 'false',
                'Description' => 'Optional app key you received from Next.'
            }
        },
        'pie' => new List<Map<String, String>>{
            new Map<String, String>{
                'API Key' => 'apiKey',
                'Required' => 'true',
                'Description' => 'API key obtained from Pie.'
            },
            new Map<String, String>{
                'Agency Code' => 'agencyCode',
                'Required' => 'true',
                'Description' => 'Agency code provided by Pie.'
            }
        },
        'travelers' => new List<Map<String, String>>{
            new Map<String, String>{
                'Producer Code' => 'producerCode',
                'Required' => 'true',
                'Description' => 'Producer Code you received from Travelers.'
            }
        }
    };

    /**
     * @description Generates HTTP headers required for Briza API authentication
     * @param apiKey The API key for Briza service authentication
     * @return Map<String, String> HTTP headers containing Content-Type and Authorization
     */
    public static Map<String, String> getHeaders(String apiKey) {
        return new Map<String, String>{ 'Content-Type' => 'application/json', 'Authorization' => 'ApiKey ' + apiKey };
    }
}
