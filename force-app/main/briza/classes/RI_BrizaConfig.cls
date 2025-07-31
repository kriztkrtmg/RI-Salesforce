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
    // public static final Map<String, List<String>> CREDENTIAL_KEYS = new Map<String, List<String>>{
    //     'amtrust' => new List<String>{ 'username', 'password', 'agentContactId', 'agentContactName' },
    //     'chubb' => new List<String>{ 'appId', 'appKey', 'producerCode', 'contractNumber' },
    //     'cna' => new List<String>{ 'contractNumber', 'branchCode', 'agentFirstName', 'agentLasttName' },
    //     'coterie' => new List<String>{ 'agencyExternalId', 'publishableKey', 'secretKey' },
    //     'hiscox' => new List<String>{ 'producerClient' },
    //     'liberty-mutual' => new List<String>{ 'agencyCode', 'partnerId', 'agentFirstName', 'agentLastName', 'niprId', 'clientAppName' },
    //     'employers' => new List<String>{ 'agencyCode', 'customerNumber' },
    //     'markel' => new List<String>{ 'portalUsername', 'agencyId', 'apiKey'},
    //     'coalition' => new List<String>{ 'username', 'password' },
    //     'btis' => new List<String>{ 'clientId', 'clientSecret' },
    //     'travelers' => new List<String>{ 'producerCode' },
    //     'next' => new List<String>{ 'agentEmailAddress', 'appKey' },
    //     'pie' => new List<String>{ 'apiKey', 'agencyCode' },
    //     'guard' => new List<String>{ 'customerLoginId', 'authPassword', 'contractNumber', 'producerSubCode' }
    // };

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
        'cna' => new List<Map<String, String>>{
            new Map<String, String>{
                'Contract Number' => 'contractNumber',
                'Required' => 'true',
                'Description' => 'The contract number. Sometimes, it is also referenced as Producer code or Customer number.'
            },
            new Map<String, String>{
                'Branch Code' => 'branchCode',
                'Required' => 'true',
                'Description' => 'The branch code.'
            },
            new Map<String, String>{
                'Agent First Name' => 'agentFirstName',
                'Required' => 'false',
                'Description' => 'Agent first name.'
            },
            new Map<String, String>{
                'Agent Last Name' => 'agentLasttName',
                'Required' => 'false',
                'Description' => 'Agent last name.'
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
        'employers' => new List<Map<String, String>>{
            new Map<String, String>{
                'Agency Code' => 'agencyCode',
                'Required' => 'true',
                'Description' => 'The agency code. This is a 7-digit number.'
            },
            new Map<String, String>{
                'Customer Number' => 'customerNumber',
                'Required' => 'true',
                'Description' => 'The primary contact number.'
            }
        },
        'guard' => new List<Map<String, String>>{
            new Map<String, String>{
                'Customer Login ID' => 'customerLoginId',
                'Required' => 'true',
                'Description' => 'API access key or Agency Service Center username issued by Guard.'
            },
            new Map<String, String>{
                'Auth Password' => 'authPassword',
                'Required' => 'true',
                'Description' => 'API secret key or Agency Service Center password issued by Guard.'
            },
            new Map<String, String>{
                'Contract Number' => 'contractNumber',
                'Required' => 'true',
                'Description' => 'Agency code used for the Guard Agency Service Center.'
            },
            new Map<String, String>{
                'Producer Sub Code' => 'producerSubCode',
                'Required' => 'true',
                'Description' => 'Producer user code used for the Guard Agency Service Center.'
            }
        },
        'hiscox' => new List<Map<String, String>>{
            new Map<String, String>{
                'Producer Client' => 'producerClient',
                'Required' => 'true',
                'Description' => 'The producer client that Hiscox assigns.'
            }
        },
        'liberty-mutual' => new List<Map<String, String>>{
            new Map<String, String>{
                'Agency Code' => 'agencyCode',
                'Required' => 'true',
                'Description' => 'The agency code. It is a 7 digit number. Also known as producer contract number.'
            },
            new Map<String, String>{
                'Partner ID' => 'partnerId',
                'Required' => 'true',
                'Description' => 'The partner ID, also knows as customer login Id.'
            },
            new Map<String, String>{
                'Agent First Name' => 'agentFirstName',
                'Required' => 'true',
                'Description' => 'The first name of the primary agent.'
            },
            new Map<String, String>{
                'Agent Last Name' => 'agentLastName',
                'Required' => 'true',
                'Description' => 'The last name of the primary agent.'
            },
            new Map<String, String>{
                'NIPR ID' => 'niprId',
                'Required' => 'true',
                'Description' => 'The NIPR ID of the agency.'
            },
            new Map<String, String>{
                'Client App Name' => 'clientAppName',
                'Required' => 'true',
                'Description' => 'The Client App Name that was given by Liberty Mutual.'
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
