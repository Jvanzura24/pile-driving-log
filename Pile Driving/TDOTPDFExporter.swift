#if canImport(UIKit)
import Foundation

/* ---------------------------------------------------------------
   TDOT pile driving record export.

   Tennessee intentionally uses the same generated pile driving record layout
   as the existing GDOT-style export, with Tennessee DOT labeling and TDOT's
   separately stored form-detail values copied into the shared layout fields.
------------------------------------------------------------------*/

enum TDOTPDFExporter {

    static func buildPileDrivingRecordPDF(_ pile: Pile) -> Data {
        var tdotPile = pile
        tdotPile.formData.gdot = pile.formData.tdot.isEmpty ? pile.formData.gdot : pile.formData.tdot
        return GDOTPDFExporter.buildPileDrivingRecordPDF(
            tdotPile,
            departmentName: "TENNESSEE DEPARTMENT OF TRANSPORTATION"
        )
    }
}
#endif
