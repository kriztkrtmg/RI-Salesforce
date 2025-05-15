import { LightningElement } from 'lwc';

export default class CarrierList extends LightningElement {
    carriers = [
        {
            carrierCode: "STILLWATER",
            carrierName: "Stillwater Insurance",
            carrierWebsite: "https://www.stillwater.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_stillwater.png",
            loginStatus: "Login Required",
            availability: {
                "Personal Auto": ["CA", "TX", "FL"],
                "Homeowners": ["CA", "TX"]
            }
        },
        {
            carrierCode: "TRAVELERS",
            carrierName: "Travelers Insurance",
            carrierWebsite: "https://www.travelers.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_travelers.png",
            loginStatus: "Login Set",
            availability: {
                "Personal Auto": ["NY", "NJ", "CT"],
                "Homeowners": ["NY", "NJ"]
            }
        },
        {
            carrierCode: "SAFECO",
            carrierName: "Safeco Insurance",
            carrierWebsite: "https://www.safeco.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_safeco.png",
            loginStatus: "Login Required",
            availability: {
                "Personal Auto": ["IL", "PA", "OH"],
                "Homeowners": ["IL", "PA"]
            }
        },
        {
            carrierCode: "ENCOMPASS",
            carrierName: "Encompass Insurance",
            carrierWebsite: "https://www.encompass.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_encompass.png",
            loginStatus: "Login Set",
            availability: {
                "Personal Auto": ["GA", "AL", "MS"],
                "Homeowners": ["GA", "AL"]
            }
        },
        {
            carrierCode: "PROGRESSIVE",
            carrierName: "Progressive Insurance",
            carrierWebsite: "https://www.progressive.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_progressive.png",
            loginStatus: "Login Required",
            availability: {
                "Personal Auto": ["CA", "TX", "FL", "NY"],
                "Homeowners": ["CA", "TX", "FL"]
            }
        },
        {
            carrierCode: "ALLSTATE",
            carrierName: "Allstate Insurance",
            carrierWebsite: "https://www.allstate.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_allstate.png",
            loginStatus: "Login Set",
            availability: {
                "Personal Auto": ["TX", "FL", "NY", "IL"],
                "Homeowners": ["TX", "FL", "NY"]
            }
        },
        {
            carrierCode: "STATE_FARM",
            carrierName: "State Farm Insurance",
            carrierWebsite: "https://www.statefarm.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_statefarm.png",
            loginStatus: "Login Required",
            availability: {
                "Personal Auto": ["FL", "NY", "IL", "PA"],
                "Homeowners": ["FL", "NY", "IL"]
            }
        },
        {
            carrierCode: "LIBERTY_MUTUAL",
            carrierName: "Liberty Mutual Insurance",
            carrierWebsite: "https://www.libertymutual.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_libertymutual.png",
            loginStatus: "Login Set",
            availability: {
                "Personal Auto": ["NY", "IL", "PA", "OH"],
                "Homeowners": ["NY", "IL", "PA"]
            }
        },
        {
            carrierCode: "NATIONWIDE",
            carrierName: "Nationwide Insurance",
            carrierWebsite: "https://www.nationwide.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_nationwide.png",
            loginStatus: "Login Required",
            availability: {
                "Personal Auto": ["IL", "PA", "OH", "GA"],
                "Homeowners": ["IL", "PA", "OH"]
            }
        },
        {
            carrierCode: "FARMERS",
            carrierName: "Farmers Insurance",
            carrierWebsite: "https://www.farmers.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_farmers.png",
            loginStatus: "Login Set",
            availability: {
                "Personal Auto": ["PA", "OH", "GA", "AL"],
                "Homeowners": ["PA", "OH", "GA"]
            }
        },
        {
            carrierCode: "GEICO",
            carrierName: "GEICO Insurance",
            carrierWebsite: "https://www.geico.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_geico.png",
            loginStatus: "Login Required",
            availability: {
                "Personal Auto": ["OH", "GA", "AL", "MS"],
                "Homeowners": ["OH", "GA", "AL"]
            }
        },
        {
            carrierCode: "METLIFE",
            carrierName: "MetLife Insurance",
            carrierWebsite: "https://www.metlife.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_metlife.png",
            loginStatus: "Login Set",
            availability: {
                "Personal Auto": ["GA", "AL", "MS", "LA"],
                "Homeowners": ["GA", "AL", "MS"]
            }
        },
        {
            carrierCode: "THE_HARTFORD",
            carrierName: "The Hartford Insurance",
            carrierWebsite: "https://www.thehartford.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_thehartford.png",
            loginStatus: "Login Required",
            availability: {
                "Personal Auto": ["AL", "MS", "LA", "AR"],
                "Homeowners": ["AL", "MS", "LA"]
            }
        },
        {
            carrierCode: "CHUBB",
            carrierName: "Chubb Insurance",
            carrierWebsite: "https://www.chubb.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_chubb.png",
            loginStatus: "Login Set",
            availability: {
                "Personal Auto": ["MS", "LA", "AR", "OK"],
                "Homeowners": ["MS", "LA", "AR"]
            }
        },
        {
            carrierCode: "AIG",
            carrierName: "AIG Insurance",
            carrierWebsite: "https://www.aig.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_aig.png",
            loginStatus: "Login Required",
            availability: {
                "Personal Auto": ["LA", "AR", "OK", "MO"],
                "Homeowners": ["LA", "AR", "OK"]
            }
        },
        {
            carrierCode: "AMERICAN_FAMILY",
            carrierName: "American Family Insurance",
            carrierWebsite: "https://www.amfam.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_americanfamily.png",
            loginStatus: "Login Set",
            availability: {
                "Personal Auto": ["AR", "OK", "MO", "KS"],
                "Homeowners": ["AR", "OK", "MO"]
            }
        },
        {
            carrierCode: "ERIE",
            carrierName: "Erie Insurance",
            carrierWebsite: "https://www.erieinsurance.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_erie.png",
            loginStatus: "Login Required",
            availability: {
                "Personal Auto": ["OK", "MO", "KS", "NE"],
                "Homeowners": ["OK", "MO", "KS"]
            }
        },
        {
            carrierCode: "AUTO_OWNERS",
            carrierName: "Auto-Owners Insurance",
            carrierWebsite: "https://www.auto-owners.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_autoowners.png",
            loginStatus: "Login Set",
            availability: {
                "Personal Auto": ["MO", "KS", "NE", "IA"],
                "Homeowners": ["MO", "KS", "NE"]
            }
        },
        {
            carrierCode: "AMICA",
            carrierName: "Amica Insurance",
            carrierWebsite: "https://www.amica.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_amica.png",
            loginStatus: "Login Required",
            availability: {
                "Personal Auto": ["KS", "NE", "IA", "MN"],
                "Homeowners": ["KS", "NE", "IA"]
            }
        },
        {
            carrierCode: "MAPFRE",
            carrierName: "MAPFRE Insurance",
            carrierWebsite: "https://www.mapfre.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_mapfre.png",
            loginStatus: "Login Set",
            availability: {
                "Personal Auto": ["NE", "IA", "MN", "WI"],
                "Homeowners": ["NE", "IA", "MN"]
            }
        },
        {
            carrierCode: "MERCURY",
            carrierName: "Mercury Insurance",
            carrierWebsite: "https://www.mercuryinsurance.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_mercury.png",
            loginStatus: "Login Required",
            availability: {
                "Personal Auto": ["IA", "MN", "WI", "MI"],
                "Homeowners": ["IA", "MN", "WI"]
            }
        },
        {
            carrierCode: "KEMPER",
            carrierName: "Kemper Insurance",
            carrierWebsite: "https://www.kemper.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_kemper.png",
            loginStatus: "Login Set",
            availability: {
                "Personal Auto": ["MN", "WI", "MI", "IN"],
                "Homeowners": ["MN", "WI", "MI"]
            }
        },
        {
            carrierCode: "CSAA",
            carrierName: "CSAA Insurance",
            carrierWebsite: "https://www.csaa.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_csaa.png",
            loginStatus: "Login Required",
            availability: {
                "Personal Auto": ["WI", "MI", "IN", "OH"],
                "Homeowners": ["WI", "MI", "IN"]
            }
        },
        {
            carrierCode: "HANOVER",
            carrierName: "Hanover Insurance",
            carrierWebsite: "https://www.hanover.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_hanover.png",
            loginStatus: "Login Set",
            availability: {
                "Personal Auto": ["MI", "IN", "OH", "KY"],
                "Homeowners": ["MI", "IN", "OH"]
            }
        },
        {
            carrierCode: "PLYMOUTH_ROCK",
            carrierName: "Plymouth Rock Insurance",
            carrierWebsite: "https://www.plymouthrock.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_plymouthrock.png",
            loginStatus: "Login Required",
            availability: {
                "Personal Auto": ["IN", "OH", "KY", "WV"],
                "Homeowners": ["IN", "OH", "KY"]
            }
        },
        {
            carrierCode: "PURE",
            carrierName: "PURE Insurance",
            carrierWebsite: "https://www.pureinsurance.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_pure.png",
            loginStatus: "Login Set",
            availability: {
                "Personal Auto": ["OH", "KY", "WV", "VA"],
                "Homeowners": ["OH", "KY", "WV"]
            }
        },
        {
            carrierCode: "CINCINNATI",
            carrierName: "Cincinnati Insurance",
            carrierWebsite: "https://www.cinfin.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_cincinnati.png",
            loginStatus: "Login Required",
            availability: {
                "Personal Auto": ["KY", "WV", "VA", "NC"],
                "Homeowners": ["KY", "WV", "VA"]
            }
        },
        {
            carrierCode: "GRANGE",
            carrierName: "Grange Insurance",
            carrierWebsite: "https://www.grangeinsurance.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_grange.png",
            loginStatus: "Login Set",
            availability: {
                "Personal Auto": ["WV", "VA", "NC", "SC"],
                "Homeowners": ["WV", "VA", "NC"]
            }
        },
        {
            carrierCode: "WESTFIELD",
            carrierName: "Westfield Insurance",
            carrierWebsite: "https://www.westfieldinsurance.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_westfield.png",
            loginStatus: "Login Required",
            availability: {
                "Personal Auto": ["VA", "NC", "SC", "GA"],
                "Homeowners": ["VA", "NC", "SC"]
            }
        },
        {
            carrierCode: "SHELTER",
            carrierName: "Shelter Insurance",
            carrierWebsite: "https://www.shelterinsurance.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_shelter.png",
            loginStatus: "Login Set",
            availability: {
                "Personal Auto": ["NC", "SC", "GA", "FL"],
                "Homeowners": ["NC", "SC", "GA"]
            }
        },
        {
            carrierCode: "ARBELLA",
            carrierName: "Arbella Insurance",
            carrierWebsite: "https://www.arbella.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_arbella.png",
            loginStatus: "Login Required",
            availability: {
                "Personal Auto": ["SC", "GA", "FL", "AL"],
                "Homeowners": ["SC", "GA", "FL"]
            }
        },
        {
            carrierCode: "BRISTOL_WEST",
            carrierName: "Bristol West Insurance",
            carrierWebsite: "https://www.bristolwest.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_bristolwest.png",
            loginStatus: "Login Set",
            availability: {
                "Personal Auto": ["GA", "FL", "AL", "MS"],
                "Homeowners": ["GA", "FL", "AL"]
            }
        },
        {
            carrierCode: "DAIRYLAND",
            carrierName: "Dairyland Insurance",
            carrierWebsite: "https://www.dairylandinsurance.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_dairyland.png",
            loginStatus: "Login Required",
            availability: {
                "Personal Auto": ["FL", "AL", "MS", "LA"],
                "Homeowners": ["FL", "AL", "MS"]
            }
        },
        {
            carrierCode: "DIRECT_AUTO",
            carrierName: "Direct Auto Insurance",
            carrierWebsite: "https://www.directauto.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_directauto.png",
            loginStatus: "Login Set",
            availability: {
                "Personal Auto": ["AL", "MS", "LA", "AR"],
                "Homeowners": ["AL", "MS", "LA"]
            }
        },
        {
            carrierCode: "ELEPHANT",
            carrierName: "Elephant Insurance",
            carrierWebsite: "https://www.elephant.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_elephant.png",
            loginStatus: "Login Required",
            availability: {
                "Personal Auto": ["MS", "LA", "AR", "OK"],
                "Homeowners": ["MS", "LA", "AR"]
            }
        },
        {
            carrierCode: "GAINSCO",
            carrierName: "GAINSCO Insurance",
            carrierWebsite: "https://www.gainsco.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_gainsco.png",
            loginStatus: "Login Set",
            availability: {
                "Personal Auto": ["LA", "AR", "OK", "MO"],
                "Homeowners": ["LA", "AR", "OK"]
            }
        },
        {
            carrierCode: "INFINITY",
            carrierName: "Infinity Insurance",
            carrierWebsite: "https://www.infinityauto.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_infinity.png",
            loginStatus: "Login Required",
            availability: {
                "Personal Auto": ["AR", "OK", "MO", "KS"],
                "Homeowners": ["AR", "OK", "MO"]
            }
        },
        {
            carrierCode: "NATIONAL_GENERAL",
            carrierName: "National General Insurance",
            carrierWebsite: "https://www.nationalgeneral.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_nationalgeneral.png",
            loginStatus: "Login Set",
            availability: {
                "Personal Auto": ["OK", "MO", "KS", "NE"],
                "Homeowners": ["OK", "MO", "KS"]
            }
        },
        {
            carrierCode: "THE_GENERAL",
            carrierName: "The General Insurance",
            carrierWebsite: "https://www.thegeneral.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_thegeneral.png",
            loginStatus: "Login Required",
            availability: {
                "Personal Auto": ["MO", "KS", "NE", "IA"],
                "Homeowners": ["MO", "KS", "NE"]
            }
        },
        {
            carrierCode: "UNITED_AUTO",
            carrierName: "United Auto Insurance",
            carrierWebsite: "https://www.unitedauto.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_unitedauto.png",
            loginStatus: "Login Set",
            availability: {
                "Personal Auto": ["KS", "NE", "IA", "MN"],
                "Homeowners": ["KS", "NE", "IA"]
            }
        },
        {
            carrierCode: "ASSURANT",
            carrierName: "Assurant Insurance",
            carrierWebsite: "https://www.assurant.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_assurant.png",
            loginStatus: "Login Required",
            availability: {
                "Personal Auto": ["NE", "IA", "MN", "WI"],
                "Homeowners": ["NE", "IA", "MN"]
            }
        },
        {
            carrierCode: "ASPEN",
            carrierName: "Aspen Insurance",
            carrierWebsite: "https://www.aspen.co",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_aspen.png",
            loginStatus: "Login Set",
            availability: {
                "Personal Auto": ["IA", "MN", "WI", "MI"],
                "Homeowners": ["IA", "MN", "WI"]
            }
        },
        {
            carrierCode: "ARROWHEAD",
            carrierName: "Arrowhead Insurance",
            carrierWebsite: "https://www.arrowhead.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_arrowhead.png",
            loginStatus: "Login Required",
            availability: {
                "Personal Auto": ["MN", "WI", "MI", "IN"],
                "Homeowners": ["MN", "WI", "MI"]
            }
        },
        {
            carrierCode: "BERKSHIRE_HATHAWAY",
            carrierName: "Berkshire Hathaway Insurance",
            carrierWebsite: "https://www.berkshirehathaway.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_berkshirehathaway.png",
            loginStatus: "Login Set",
            availability: {
                "Personal Auto": ["WI", "MI", "IN", "OH"],
                "Homeowners": ["WI", "MI", "IN"]
            }
        },
        {
            carrierCode: "CNA",
            carrierName: "CNA Insurance",
            carrierWebsite: "https://www.cna.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_cna.png",
            loginStatus: "Login Required",
            availability: {
                "Personal Auto": ["MI", "IN", "OH", "KY"],
                "Homeowners": ["MI", "IN", "OH"]
            }
        },
        {
            carrierCode: "MARKEL",
            carrierName: "Markel Insurance",
            carrierWebsite: "https://www.markel.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_markel.png",
            loginStatus: "Login Set",
            availability: {
                "Personal Auto": ["IN", "OH", "KY", "WV"],
                "Homeowners": ["IN", "OH", "KY"]
            }
        },
        {
            carrierCode: "RLI",
            carrierName: "RLI Insurance",
            carrierWebsite: "https://www.rlicorp.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_rli.png",
            loginStatus: "Login Required",
            availability: {
                "Personal Auto": ["OH", "KY", "WV", "VA"],
                "Homeowners": ["OH", "KY", "WV"]
            }
        },
        {
            carrierCode: "TOKIO_MARINE",
            carrierName: "Tokio Marine Insurance",
            carrierWebsite: "https://www.tokiomarine.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_tokiomarine.png",
            loginStatus: "Login Set",
            availability: {
                "Personal Auto": ["KY", "WV", "VA", "NC"],
                "Homeowners": ["KY", "WV", "VA"]
            }
        },
        {
            carrierCode: "ZURICH",
            carrierName: "Zurich Insurance",
            carrierWebsite: "https://www.zurich.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_zurich.png",
            loginStatus: "Login Required",
            availability: {
                "Personal Auto": ["WV", "VA", "NC", "SC"],
                "Homeowners": ["WV", "VA", "NC"]
            }
        },
        {
            carrierCode: "QBE",
            carrierName: "QBE Insurance",
            carrierWebsite: "https://www.qbe.com",
            carrierLogo: "https://s3.amazonaws.com/ri.sage-image/carriers/ic_qbe.png",
            loginStatus: "Login Set",
            availability: {
                "Personal Auto": ["VA", "NC", "SC", "GA"],
                "Homeowners": ["VA", "NC", "SC"]
            }
        }
    ];

    handleViewDetails(event) {
        const carrier = event.detail;
        // Handle view details action
        console.log('View details for carrier:', carrier);
    }

    handleSetLogin(event) {
        const carrier = event.detail;
        // Handle set login action
        console.log('Set login for carrier:', carrier);
    }
} 