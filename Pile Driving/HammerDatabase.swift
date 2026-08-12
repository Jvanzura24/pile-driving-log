import Foundation

let hammerTypes = [
    "Diesel – open end",
    "Diesel – closed end",
    "Air / steam",
    "Hydraulic",
    "Vibratory",
    "Other",
]

struct HammerSpec {
    let model: String
    let type: String
    /// nil where the manufacturer only publishes total hammer weight, not ram weight alone.
    let ramWeightLb: Double?
    let ratedEnergyFtLb: Double
}

/* Reference hammer specs, compiled from published manufacturer literature
   (ICEUSA.com product catalog; GeoQuip USA / Dawson hydraulic hammer spec
   sheets; Bauer-Pileco diesel hammer brochure; APE figures from the GRLWEAP
   hammer database published by Pile Dynamics; DELMAG figures from the
   official DELMAG diesel pile hammer brochure, 10/2018 edition). Ram weight
   and rated energy are the figures manufacturers publish for each model —
   actual field performance depends on fuel setting, stroke, and hammer
   condition, so treat these as a starting point and confirm against the
   hammer's data plate. */
enum HammerDatabase {
    static let manufacturers = ["APE", "Delmag", "ICE", "GeoQuip (Dawson)", "Pileco"]

    static let byManufacturer: [String: [HammerSpec]] = [
        "APE": [
            HammerSpec(model: "D1-42", type: "Diesel – open end", ramWeightLb: 208, ratedEnergyFtLb: 1317),
            HammerSpec(model: "D8-42", type: "Diesel – open end", ramWeightLb: 1760, ratedEnergyFtLb: 19800),
            HammerSpec(model: "D12-42", type: "Diesel – open end", ramWeightLb: 2646, ratedEnergyFtLb: 29767),
            HammerSpec(model: "D16-42", type: "Diesel – open end", ramWeightLb: 3528, ratedEnergyFtLb: 39690),
            HammerSpec(model: "D19-42", type: "Diesel – open end", ramWeightLb: 4189, ratedEnergyFtLb: 47126),
            HammerSpec(model: "D25-42", type: "Diesel – open end", ramWeightLb: 5512, ratedEnergyFtLb: 62010),
            HammerSpec(model: "D30-42", type: "Diesel – open end", ramWeightLb: 6615, ratedEnergyFtLb: 74419),
            HammerSpec(model: "D36-42", type: "Diesel – open end", ramWeightLb: 7938, ratedEnergyFtLb: 89303),
            HammerSpec(model: "D46-42", type: "Diesel – open end", ramWeightLb: 10143, ratedEnergyFtLb: 114109),
            HammerSpec(model: "D50-42", type: "Diesel – open end", ramWeightLb: 11025, ratedEnergyFtLb: 124031),
            HammerSpec(model: "D62-42", type: "Diesel – open end", ramWeightLb: 13671, ratedEnergyFtLb: 153799),
            HammerSpec(model: "D70-42", type: "Diesel – open end", ramWeightLb: 15435, ratedEnergyFtLb: 173644),
            HammerSpec(model: "D80-42", type: "Diesel – open end", ramWeightLb: 17640, ratedEnergyFtLb: 198450),
            HammerSpec(model: "D100-42", type: "Diesel – open end", ramWeightLb: 22050, ratedEnergyFtLb: 248062),
            HammerSpec(model: "D125-42", type: "Diesel – open end", ramWeightLb: 27563, ratedEnergyFtLb: 310084),
            HammerSpec(model: "D138-42", type: "Diesel – open end", ramWeightLb: 30400, ratedEnergyFtLb: 342000),
            HammerSpec(model: "D160-42", type: "Diesel – open end", ramWeightLb: 35280, ratedEnergyFtLb: 396900),
            HammerSpec(model: "D180-42", type: "Diesel – open end", ramWeightLb: 39690, ratedEnergyFtLb: 446512),
            HammerSpec(model: "D220-42", type: "Diesel – open end", ramWeightLb: 48460, ratedEnergyFtLb: 540814),
            HammerSpec(model: "D225-42", type: "Diesel – open end", ramWeightLb: 49600, ratedEnergyFtLb: 558000),
        ],
        "Delmag": [
            HammerSpec(model: "D6-32", type: "Diesel – open end", ramWeightLb: 1320, ratedEnergyFtLb: 14015),
            HammerSpec(model: "D8-22", type: "Diesel – open end", ramWeightLb: 1765, ratedEnergyFtLb: 19915),
            HammerSpec(model: "D12-42", type: "Diesel – open end", ramWeightLb: 2820, ratedEnergyFtLb: 33930),
            HammerSpec(model: "D12-52", type: "Diesel – open end", ramWeightLb: 2820, ratedEnergyFtLb: 33930),
            HammerSpec(model: "D16-32", type: "Diesel – open end", ramWeightLb: 3530, ratedEnergyFtLb: 39830),
            HammerSpec(model: "D19-42", type: "Diesel – open end", ramWeightLb: 4010, ratedEnergyFtLb: 48680),
            HammerSpec(model: "D19-52", type: "Diesel – open end", ramWeightLb: 4010, ratedEnergyFtLb: 48680),
            HammerSpec(model: "D25-32", type: "Diesel – open end", ramWeightLb: 5510, ratedEnergyFtLb: 66380),
            HammerSpec(model: "D25-52", type: "Diesel – open end", ramWeightLb: 5510, ratedEnergyFtLb: 66380),
            HammerSpec(model: "D30-32", type: "Diesel – open end", ramWeightLb: 6610, ratedEnergyFtLb: 75970),
            HammerSpec(model: "D30-52", type: "Diesel – open end", ramWeightLb: 6610, ratedEnergyFtLb: 75970),
            HammerSpec(model: "D36-32", type: "Diesel – open end", ramWeightLb: 7940, ratedEnergyFtLb: 90720),
            HammerSpec(model: "D46-32", type: "Diesel – open end", ramWeightLb: 10140, ratedEnergyFtLb: 122435),
            HammerSpec(model: "D62-22", type: "Diesel – open end", ramWeightLb: 13640, ratedEnergyFtLb: 165215),
            HammerSpec(model: "D80-23", type: "Diesel – open end", ramWeightLb: 17600, ratedEnergyFtLb: 212420),
            HammerSpec(model: "D100-13", type: "Diesel – open end", ramWeightLb: 22000, ratedEnergyFtLb: 265520),
            HammerSpec(model: "D150-42", type: "Diesel – open end", ramWeightLb: 33000, ratedEnergyFtLb: 377630),
            HammerSpec(model: "D200-42", type: "Diesel – open end", ramWeightLb: 44000, ratedEnergyFtLb: 503036),
            HammerSpec(model: "D260-32", type: "Diesel – open end", ramWeightLb: 57320, ratedEnergyFtLb: 638000),
            HammerSpec(model: "D300-32", type: "Diesel – open end", ramWeightLb: 66140, ratedEnergyFtLb: 739000),
            HammerSpec(model: "D400-32", type: "Diesel – open end", ramWeightLb: 88190, ratedEnergyFtLb: 984600),
        ],
        "ICE": [
            HammerSpec(model: "I-8V2", type: "Diesel – open end", ramWeightLb: 1764, ratedEnergyFtLb: 20675),
            HammerSpec(model: "I-12V2", type: "Diesel – open end", ramWeightLb: 2822, ratedEnergyFtLb: 32330),
            HammerSpec(model: "I-19V2", type: "Diesel – open end", ramWeightLb: 4015, ratedEnergyFtLb: 49150),
            HammerSpec(model: "I-30V2", type: "Diesel – open end", ramWeightLb: 6615, ratedEnergyFtLb: 83370),
            HammerSpec(model: "I-36V2", type: "Diesel – open end", ramWeightLb: 7940, ratedEnergyFtLb: 103740),
            HammerSpec(model: "I-46V2", type: "Diesel – open end", ramWeightLb: 10141, ratedEnergyFtLb: 132550),
            HammerSpec(model: "I-62V2", type: "Diesel – open end", ramWeightLb: 14595, ratedEnergyFtLb: 216330),
            HammerSpec(model: "I-80V2", type: "Diesel – open end", ramWeightLb: 17640, ratedEnergyFtLb: 264600),
            HammerSpec(model: "I-100V2", type: "Diesel – open end", ramWeightLb: 22050, ratedEnergyFtLb: 330760),
            HammerSpec(model: "I-125V2", type: "Diesel – open end", ramWeightLb: 27560, ratedEnergyFtLb: 411910),
            HammerSpec(model: "I-138", type: "Diesel – open end", ramWeightLb: 30420, ratedEnergyFtLb: 465400),
            HammerSpec(model: "I-160V2", type: "Diesel – open end", ramWeightLb: 35275, ratedEnergyFtLb: 579330),
            HammerSpec(model: "D-8", type: "Diesel – open end", ramWeightLb: 1764, ratedEnergyFtLb: 20675),
            HammerSpec(model: "D-12", type: "Diesel – open end", ramWeightLb: 2822, ratedEnergyFtLb: 32330),
            HammerSpec(model: "D-19", type: "Diesel – open end", ramWeightLb: 4015, ratedEnergyFtLb: 49150),
            HammerSpec(model: "D-30", type: "Diesel – open end", ramWeightLb: 6615, ratedEnergyFtLb: 83370),
            HammerSpec(model: "D-36", type: "Diesel – open end", ramWeightLb: 7940, ratedEnergyFtLb: 103740),
            HammerSpec(model: "D-46", type: "Diesel – open end", ramWeightLb: 10141, ratedEnergyFtLb: 132550),
            HammerSpec(model: "D-62", type: "Diesel – open end", ramWeightLb: 14595, ratedEnergyFtLb: 216330),
            HammerSpec(model: "D-80", type: "Diesel – open end", ramWeightLb: 17640, ratedEnergyFtLb: 264600),
            HammerSpec(model: "D-100", type: "Diesel – open end", ramWeightLb: 22050, ratedEnergyFtLb: 330760),
            HammerSpec(model: "D-125", type: "Diesel – open end", ramWeightLb: 27560, ratedEnergyFtLb: 411910),
            HammerSpec(model: "D-138", type: "Diesel – open end", ramWeightLb: 30420, ratedEnergyFtLb: 465400),
            HammerSpec(model: "D-160", type: "Diesel – open end", ramWeightLb: 35275, ratedEnergyFtLb: 579330),
            HammerSpec(model: "D-180", type: "Diesel – open end", ramWeightLb: 39683, ratedEnergyFtLb: 686519),
            HammerSpec(model: "IP2", type: "Hydraulic", ramWeightLb: nil, ratedEnergyFtLb: 17350),
            HammerSpec(model: "IP3", type: "Hydraulic", ramWeightLb: nil, ratedEnergyFtLb: 26400),
            HammerSpec(model: "IP4", type: "Hydraulic", ramWeightLb: nil, ratedEnergyFtLb: 35200),
            HammerSpec(model: "IP5", type: "Hydraulic", ramWeightLb: nil, ratedEnergyFtLb: 44000),
            HammerSpec(model: "IP7", type: "Hydraulic", ramWeightLb: nil, ratedEnergyFtLb: 61600),
            HammerSpec(model: "IP10", type: "Hydraulic", ramWeightLb: nil, ratedEnergyFtLb: 88000),
            HammerSpec(model: "IP1513", type: "Hydraulic", ramWeightLb: nil, ratedEnergyFtLb: 141000),
            HammerSpec(model: "IP1514", type: "Hydraulic", ramWeightLb: nil, ratedEnergyFtLb: 152000),
            HammerSpec(model: "IP1516", type: "Hydraulic", ramWeightLb: nil, ratedEnergyFtLb: 173600),
            HammerSpec(model: "IP1520", type: "Hydraulic", ramWeightLb: nil, ratedEnergyFtLb: 217000),
            HammerSpec(model: "IP1530", type: "Hydraulic", ramWeightLb: nil, ratedEnergyFtLb: 325500),
            HammerSpec(model: "IP1535", type: "Hydraulic", ramWeightLb: nil, ratedEnergyFtLb: 380000),
            HammerSpec(model: "IP1540", type: "Hydraulic", ramWeightLb: nil, ratedEnergyFtLb: 434000),
            HammerSpec(model: "IP1560", type: "Hydraulic", ramWeightLb: nil, ratedEnergyFtLb: 651000),
        ],
        "GeoQuip (Dawson)": [
            HammerSpec(model: "HPH1200", type: "Hydraulic", ramWeightLb: 2300, ratedEnergyFtLb: 8680),
            HammerSpec(model: "HPH1800e", type: "Hydraulic", ramWeightLb: 3300, ratedEnergyFtLb: 13750),
            HammerSpec(model: "HPH2400e", type: "Hydraulic", ramWeightLb: 4189, ratedEnergyFtLb: 17360),
            HammerSpec(model: "HPH4500", type: "Hydraulic", ramWeightLb: 7840, ratedEnergyFtLb: 32560),
            HammerSpec(model: "HPH6500", type: "Hydraulic", ramWeightLb: 10250, ratedEnergyFtLb: 47000),
            HammerSpec(model: "HPH9000", type: "Hydraulic", ramWeightLb: 10450, ratedEnergyFtLb: 66400),
            HammerSpec(model: "HPH15000e", type: "Hydraulic", ramWeightLb: 26450, ratedEnergyFtLb: 110600),
        ],
        "Pileco": [
            HammerSpec(model: "D6-32", type: "Diesel – open end", ramWeightLb: 1320, ratedEnergyFtLb: 12570),
            HammerSpec(model: "D8-22", type: "Diesel – open end", ramWeightLb: 1770, ratedEnergyFtLb: 18760),
            HammerSpec(model: "D12-42", type: "Diesel – open end", ramWeightLb: 2820, ratedEnergyFtLb: 29840),
            HammerSpec(model: "D19-42", type: "Diesel – open end", ramWeightLb: 4015, ratedEnergyFtLb: 42480),
            HammerSpec(model: "D25-32", type: "Diesel – open end", ramWeightLb: 5515, ratedEnergyFtLb: 58300),
            HammerSpec(model: "D30-32", type: "Diesel – open end", ramWeightLb: 6615, ratedEnergyFtLb: 69925),
            HammerSpec(model: "D36-32", type: "Diesel – open end", ramWeightLb: 7940, ratedEnergyFtLb: 83950),
            HammerSpec(model: "D46-32", type: "Diesel – open end", ramWeightLb: 10145, ratedEnergyFtLb: 107280),
            HammerSpec(model: "D62-22", type: "Diesel – open end", ramWeightLb: 13670, ratedEnergyFtLb: 161640),
            HammerSpec(model: "D80-23", type: "Diesel – open end", ramWeightLb: 17640, ratedEnergyFtLb: 197150),
            HammerSpec(model: "D100-13", type: "Diesel – open end", ramWeightLb: 22045, ratedEnergyFtLb: 246390),
            HammerSpec(model: "D125-32", type: "Diesel – open end", ramWeightLb: 27560, ratedEnergyFtLb: 308025),
            HammerSpec(model: "D138-32", type: "Diesel – open end", ramWeightLb: 30420, ratedEnergyFtLb: 340000),
            HammerSpec(model: "D160-32", type: "Diesel – open end", ramWeightLb: 35275, ratedEnergyFtLb: 394250),
            HammerSpec(model: "D180-32", type: "Diesel – open end", ramWeightLb: 39680, ratedEnergyFtLb: 443500),
            HammerSpec(model: "D225-22", type: "Diesel – open end", ramWeightLb: 49612, ratedEnergyFtLb: 564970),
            HammerSpec(model: "D250-22", type: "Diesel – open end", ramWeightLb: 55050, ratedEnergyFtLb: 631351),
            HammerSpec(model: "D280-22", type: "Diesel – open end", ramWeightLb: 61729, ratedEnergyFtLb: 688145),
            HammerSpec(model: "D800-12", type: "Diesel – open end", ramWeightLb: 176370, ratedEnergyFtLb: 1965603),
        ],
    ]
}
