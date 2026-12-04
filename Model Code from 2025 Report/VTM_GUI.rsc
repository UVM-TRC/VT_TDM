Macro "The VTM"

	RunDbox("VTTravelModel")

endMacro

//**************************OPENING DIALOG BOXES****************************//

//Introduces the Model, allows the user to identify input tables and set relevant parameters, then calls the appropriate macros in the appropriate order
Dbox "VTTravelModel" Title: "The Vermont Travel Model - Inputs"

	//Specify a forecast period
	Text 1, 0.5 Variable: "Forecast Period (from 2010):"
	Edit Real 40, 0.5, 15, 1 variable: period

	//For debugging, set the convergence level to 0.01, otherwise, set it to 0.001
	Text 1, 4.5 Variable: "Traffic assignment convergence level:"
	Edit Real 40, 4.5, 15, 1 variable: conv

	//Escape button to close the dialog box
	Button "Escape" 1, 12.5, 15 do
		Return()
		endItem

    //Button used to access the Subarea and Network Criticality Procedures"
	Button "Apply Subarea and Network Criticality" 1, 8.5, 36 do
		RunDbox("Subarea", &rn_sa, &rn_nc, &nMC)
        endItem

	//Run button begins execution of the macros

	Button "Run" 40, 12.5, 15 do

        //Path specs
        new_path = "C:\\Vermont Model\\Current Model"
        vtm_map = new_path + "\\GIS Files\\The Vermont Travel Model.map"
        voef_table = new_path + "\\Input Files\\VTM VO_EF Table2009.bin"
        triprate_table = new_path + "\\Input Files\\VTM Trip Rate Table2009.bin"
        reg_coeffs = new_path + "\\Input Files\\RegressionCoefficients2009.bin"
        dist_coeffs = new_path + "\\Input Files\\TripDistImpedanceSpecs2009.bin"
        fric_facs = new_path + "\\Input Files\\LDFrictionFactors2009.bin"
        cross_class = new_path + "\\Input Files\\HHTypeByTown_2009.bin"
        growth_table = new_path + "\\Growth Forecasts\\Growth Rates.bin"
        out_path = new_path + "\\Output"

        //Create directories for all outputs
        CreateDirectory(out_path + "\\Base_Year_2010")
        CreateDirectory(out_path + "\\Update_Year_2015")
        CreateDirectory(out_path + "\\Update_Year_2019")
        CreateDirectory(out_path + "\\Base_Year_Update_2022")
			
        //The 2010 run
        forecast = 0
		base = 2010
        pass_growth = 0.000
        truck_growth = 0.000
        
        RunMacro("TripGenCross", out_path, triprate_table, new_path, vtm_map, forecast, period, cross_class, base)
        RunMacro("TripGenReg", out_path, vtm_map, reg_coeffs, forecast, period, base)
        RunMacro("P-A Balance and External Generation", out_path, vtm_map, voef_table, forecast, period, base)
        RunMacro ("GravityDist", out_path, vtm_map, dist_coeffs, fric_facs, forecast, period, base)
        RunMacro("BackHomePTstoVTs", new_path, out_path, vtm_map, voef_table, forecast, period, growth_table, base)
        RunMacro("Assignment", new_path, out_path, vtm_map, forecast, period, dist_coeffs, conv, base)

        //The 2015 run
        forecast2015 = 1
        period2015 = 5
        pass_growth2015 = 0.0004432
        truck_growth2015 = 0.0001
        growth_table2015 = new_path + "\\Growth Forecasts\\2010-2015 Growth Rates.bin"
        RunMacro("Forecast", out_path, vtm_map, period2015, growth_table2015, pass_growth2015, truck_growth2015)
        RunMacro("TripGenCross", out_path, triprate_table, new_path, vtm_map, forecast2015, period2015, cross_class, base)
        RunMacro("TripGenReg", out_path, vtm_map, reg_coeffs, forecast2015, period2015, base)
        RunMacro("P-A Balance and External Generation", out_path, vtm_map, voef_table, forecast2015, period2015, base)
        RunMacro ("GravityDist", out_path, vtm_map, dist_coeffs, fric_facs, forecast2015, period2015, base)
        RunMacro("BackHomePTstoVTs", new_path, out_path, vtm_map, voef_table, forecast2015, period2015, growth_table, base)
        RunMacro("Assignment", new_path, out_path, vtm_map, forecast2015, period2015, dist_coeffs, conv, base)

		//The 2019 run
        forecast2019 = 1
        period2019 = 9
        pass_growth2019 = 0.0004432
        truck_growth2019 = 0.0001
        RunMacro("Forecast", out_path, vtm_map, period2019, growth_table, pass_growth2019, truck_growth2019)
        RunMacro("TripGenCross", out_path, triprate_table, new_path, vtm_map, forecast2019, period2019, cross_class, base)
        RunMacro("TripGenReg", out_path, vtm_map, reg_coeffs, forecast2019, period2019, base)
        RunMacro("P-A Balance and External Generation", out_path, vtm_map, voef_table, forecast2019, period2019, base)
        RunMacro ("GravityDist", out_path, vtm_map, dist_coeffs, fric_facs, forecast2019, period2019, base)
        RunMacro("BackHomePTstoVTs", new_path, out_path, vtm_map, voef_table, forecast2019, period2019, growth_table, base)
        RunMacro("Assignment", new_path, out_path, vtm_map, forecast2019, period2019, dist_coeffs, conv, base)

		//The 2022 run
        forecast2022 = 0
		base = 2022
        period2022 = 12
        voef_table2022 = new_path + "\\Input Files\\VTM VO_EF Table2022.bin"
        triprate_table2022 = new_path + "\\Input Files\\VTM Trip Rate Table2022.bin"
        reg_coeffs2022 = new_path + "\\Input Files\\RegressionCoefficients2022.bin"
        dist_coeffs2022 = new_path + "\\Input Files\\TripDistImpedanceSpecs2022.bin"
        fric_facs2022 = new_path + "\\Input Files\\LDFrictionFactors2022.bin"
        cross_class2022 = new_path + "\\Input Files\\HHTypeByTown_2022.bin"
        RunMacro("TripGenCross", out_path, triprate_table2022, new_path, vtm_map, forecast2022, period2022, cross_class2022, base)
        RunMacro("TripGenReg", out_path, vtm_map, reg_coeffs2022, forecast2022, period2022, base)
        RunMacro("P-A Balance and External Generation", out_path, vtm_map, voef_table2022, forecast2022, period2022, base)
        RunMacro ("GravityDist", out_path, vtm_map, dist_coeffs2022, fric_facs2022, forecast2022, period2022, base)
        RunMacro("BackHomePTstoVTs", new_path, out_path, vtm_map, voef_table2022, forecast2022, period2022, growth_table, base)
        RunMacro("Assignment", new_path, out_path, vtm_map, forecast2022, period2022, dist_coeffs2022, conv, base)
        
        //The forecast-year run
        if period > 12 then do

            by = 2010
		    fy = by + period
		    fy_str = R2S(fy)
            CreateDirectory(out_path + "\\" + "Forecast_Year_" + fy_str)
        
			//Uses the forecasted pass_growth and truck_growth
            forecast = 1
            pass_growth = 0.021
            truck_growth = 0.001
			voef_tablefy = new_path + "\\Input Files\\VTM VO_EF Table2022.bin"
			triprate_tablefy = new_path + "\\Input Files\\VTM Trip Rate Table2022.bin"
			reg_coeffsfy = new_path + "\\Input Files\\RegressionCoefficients2022.bin"
			dist_coeffsfy = new_path + "\\Input Files\\TripDistImpedanceSpecs2022.bin"
			fric_facsfy = new_path + "\\Input Files\\LDFrictionFactors2022.bin"
			cross_classfy = new_path + "\\Input Files\\HHTypeByTown_2022.bin"
            RunMacro("Forecast", out_path, vtm_map, period, growth_table, pass_growth, truck_growth)
            RunMacro("TripGenCross", out_path, triprate_tablefy, new_path, vtm_map, forecast, period, cross_classfy, base)
            RunMacro("TripGenReg", out_path, vtm_map, reg_coeffsfy, forecast, period, base)
            RunMacro("P-A Balance and External Generation", out_path, vtm_map, voef_tablefy, forecast, period, base)
            RunMacro ("GravityDist", out_path, vtm_map, dist_coeffsfy, fric_facsfy, forecast, period, base)
            RunMacro("BackHomePTstoVTs", new_path, out_path, vtm_map, voef_tablefy, forecast, period, growth_table, base)
            RunMacro("Assignment", new_path, out_path, vtm_map, forecast, period, dist_coeffsfy, conv, base)
            
            //Run the subarea process and the criticality process if those checkboxes were checked
            if rn_sa = 1 then RunMacro("Subarea", vtm_map, period, dist_coeffsfy, out_path, rn_nc, nMC, conv)
            
            end
        
        //End the Model so the user can view the outputs
        Return()
    	endItem

endDbox

//Subarea and Network Criticality sub-dialog box, is opened from the Opening Dialog BBx, and, Upon Closing, Returns to the Opening Dialog Box
Dbox "Subarea" (rn_sa, rn_nc, nMC) Title: "SUBAREA PROCEDURE AND NETWORK CRITICALITY SIMULATIONS"
            
    Checkbox 1, 0.5 prompt: "Apply a Subarea" variable: rn_sa
            
    Checkbox 1, 2 prompt: "Run Network Criticality" variable: rn_nc
        
    Text 1, 3.5 Variable: "No. of Monte Carlo Simulations for Network Criticality:"
    Edit Integer 58, 3.5, 15, 1 variable: nMC

    //Escape button to close the dialog box without specifications
	Button "Escape" 1, 5, 15 do
		Return()
		endItem

    //Button to close the dialog box and return to the Model execution dialog box with the new specifications
	Button "Return to Model Dialog Box" 48, 5, 25 do
		Return()
		endItem
endDbox