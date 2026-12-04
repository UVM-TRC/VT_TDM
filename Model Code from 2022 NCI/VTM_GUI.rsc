Macro "The Vermont Travel Model"

	RunDbox("VTTravelModel")

endMacro

//****************** Vermont Travel Model Opening Dialog Box ******************//

//Introduces the Model, allows the user to identify input tables and set relevant parameters, then calls the appropriate macros in the appropriate order
Dbox "VTTravelModel" Title: "The Vermont Travel Model - Inputs, Selections and Parameters"

	Init do
		new_path = "Z:\\State Model\\Data and Analyses\\Analyses\\Year 14 - Improvement\\Year 14 Developing Model"
		endItem
	Close do
		Return()
		endItem

	Text 1, 0.5 Framed Variable: "BASE-YEAR INPUTS AND PARAMETERS                                                                                         "

	//Specify the map file with the road network and the TAZ layer

	Text 1, 2 Variable: "Locate the Vermont Travel Model '.map' file:"
	Edit Text 1, 3.5, 60, 1 variable: vtm_map
	Button "Browse..." 64, 3.5, 15 do
        //vtm_map = ChooseFileName({{"Map (*.map)","*.map"}}, "Select the .map file", {{"Replace Warning", "False"}})
        vtm_map = new_path + "\\GIS Files\\The Vermont Travel Model.map"
		endItem

	Text 1, 5.5 Variable: "Identify the Vehicle-Occupancy & External Fractions Table:"
	Edit Text 1, 7, 60, 1 variable: voef_table
	Button "Browse..." 64, 7, 15 do
        //triprate_table = ChooseFileName({{"Table (*.bin)","*.bin"}}, "Select the .bin table", {{"Replace Warning", "False"}})
        voef_table = new_path + "\\VTM VO_EF Table.bin"
		endItem

	//Specify the trip-rate table for estimating trip productions

	Text 1, 9 Variable: "Identify the Trip-Rate Table:"
	Edit Text 1, 10.5, 60, 1 variable: triprate_table
	Button "Browse..." 64, 10.5, 15 do
        //triprate_table = ChooseFileName({{"Table (*.bin)","*.bin"}}, "Select the .bin table", {{"Replace Warning", "False"}})
        triprate_table = new_path + "\\VTM Trip Rate Table.bin"
		endItem

	//Specify the table of regression coefficients for estimating trip attractions

	Text 1, 12.5 Variable: "Identify the Table of Regression Coefficients:"
	Edit Text 1, 14, 60, 1 variable: reg_coeffs
	Button "Browse..." 64, 14, 15 do
        //reg_coeffs = ChooseFileName({{"Table (*.bin)","*.bin"}}, "Select the .bin table", {{"Replace Warning", "False"}})
        reg_coeffs = new_path + "\\RegressionCoefficients.bin"
		endItem

	//Identify the table of coefficients and specifications for the trip distribution impedance

	Text 1, 16 Variable: "Identify the Table of Short-Distance Trip Distribution Impedance Specifications:"
	Edit Text 1, 17.5, 60, 1 variable: dist_coeffs
	Button "Browse..." 64, 17.5, 15 do
        //dist_coeffs = ChooseFileName({{"Table (*.bin)","*.bin"}}, "Select the .bin table", {{"Replace Warning", "False"}})
        dist_coeffs = new_path + "\\TripDistImpedanceSpecs.bin"
		endItem
		
	Text 1, 19.5 Variable: "Identify the Table of Friction Factors for Long-Distance Trip Distribution:"
	Edit Text 1, 21, 60, 1 variable: fric_facs
	Button "Browse..." 64, 21, 15 do
        //dist_coeffs = ChooseFileName({{"Table (*.bin)","*.bin"}}, "Select the .bin table", {{"Replace Warning", "False"}})
        fric_facs = new_path + "\\LDFrictionFactors.bin"
		endItem

	Text 1, 24 Framed Variable: "FORECAST INPUTS AND PARAMETERS                                                                                           "

	//Specify the table which contains annual growth rates by County
	Text 1, 25.5 Variable: "Table of Forecast Growth Rates by County (from 2019 on):"
	Edit Text 1, 27, 60, 1 variable: growth_table
	Button "Browse..." 64, 27, 15 do
        //growth_table = ChooseFileName({{"Table (*.bin)","*.bin"}}, "Select the .bin table", {{"Replace Warning", "False"}})
        growth_table = new_path + "\\Growth Rates.bin"
		endItem

	//Specify a forecast period
	Text 1, 29.5 Variable: "Forecast Period (from 2010):"
	Edit Real 64, 29.5, 15, 1 variable: period
    
    //Specify a growth rate for passenger vehicle sales in New England for external-far submodel
	Text 1, 31.5 Variable: "Forecast Annual Growth Rate for Passenger Vehicles in New England:"
	Edit Real 64, 31.5, 15, 1 variable: pass_growth
    
    //Specify a growth rate for heavy truck trips in New England for external-far submodel
	Text 1, 33.5 Variable: "Forecast Annual Growth Rate for Heavy Freight Truck Trips in New England:"
	Edit Real 64, 33.5, 15, 1 variable: truck_growth

	//For debugging, set the convergence level to 0.01, otherwise, set it to 0.001
	Text 1, 35.5 Variable: "Traffic assignment convergence level:"
	Edit Real 64, 35.5, 15, 1 variable: conv
	
	//Select an output path
	Text 1, 38.5 Framed Variable: "OUTPUT DIRECTORY                                                                                                                         "

	Text 1, 40 Variable: "Specify the Path and Folder for All Output Files:"
	Edit Text 1, 41.5, 60, 1 variable: out_path
	Button "Browse..." 64, 41.5, 15 do
        //out_path = ChooseDirectory("Specify the Output Path...",{vtm_map, "False", "True"})
        out_path = new_path + "\\Output"
		endItem

	//Escape button to close the dialog box
	Button "Escape" 1, 43.5, 15 do
		Return()
		endItem

    //Button used to access the Subarea and Network Criticality Procedures"
	Button "Apply Subarea and Network Criticality" 25, 43.5, 36 do
		RunDbox("Subarea", &rn_sa, &rn_nc, &nMC)
        endItem

	//Run button begins execution of the macros

	Button "Run" 64, 43.5, 15 do
			
        //The 2010 run
        forecast = 0
        
        RunMacro("TripGenCross", out_path, triprate_table, new_path, vtm_map, forecast, period)
        RunMacro("TripGenReg", out_path, vtm_map, reg_coeffs, forecast, period)
        RunMacro("P-A Balance and External Generation", out_path, vtm_map, voef_table, forecast, period)
        RunMacro ("GravityDist", out_path, vtm_map, dist_coeffs, fric_facs, forecast, period)
        RunMacro("BackHomePTstoVTs", out_path, vtm_map, voef_table, forecast, period)
        RunMacro("Assignment", out_path, vtm_map, forecast, period, dist_coeffs, conv)

        //The 2015 run
        forecast2015 = 1
        period2015 = 5
        pass_growth2015 = 0.0004432
        truck_growth2015 = 0.0001
        RunMacro("Forecast", out_path, vtm_map, period2015, growth_table, pass_growth2015, truck_growth2015)
        RunMacro("TripGenCross", out_path, triprate_table, new_path, vtm_map, forecast2015, period2015)
        RunMacro("TripGenReg", out_path, vtm_map, reg_coeffs, forecast2015, period2015)
        RunMacro("P-A Balance and External Generation", out_path, vtm_map, voef_table, forecast2015, period2015)
        RunMacro ("GravityDist", out_path, vtm_map, dist_coeffs, fric_facs, forecast2015, period2015)
        RunMacro("BackHomePTstoVTs", out_path, vtm_map, voef_table, forecast2015, period2015)
        RunMacro("Assignment", out_path, vtm_map, forecast2015, period2015, dist_coeffs, conv)

		//The 2019 run
        forecast2019 = 1
        period2019 = 9
        pass_growth2019 = 0.0004432
        truck_growth2019 = 0.0001
        RunMacro("Forecast", out_path, vtm_map, period2019, growth_table, pass_growth2019, truck_growth2019)
        RunMacro("TripGenCross", out_path, triprate_table, new_path, vtm_map, forecast2019, period2019)
        RunMacro("TripGenReg", out_path, vtm_map, reg_coeffs, forecast2019, period2019)
        RunMacro("P-A Balance and External Generation", out_path, vtm_map, voef_table, forecast2019, period2019)
        RunMacro ("GravityDist", out_path, vtm_map, dist_coeffs, fric_facs, forecast2019, period2019)
        RunMacro("BackHomePTstoVTs", out_path, vtm_map, voef_table, forecast2019, period2019)
        RunMacro("Assignment", out_path, vtm_map, forecast2019, period2019, dist_coeffs, conv)
        
        //The forecast-year run
        if period > 9 then do
        
			//Uses the pass_growth and truck_growth that are input to the dialog box
            forecast = 1
            RunMacro("Forecast", out_path, vtm_map, period, growth_table, pass_growth, truck_growth)
            RunMacro("TripGenCross", out_path, triprate_table, new_path, vtm_map, forecast, period)
            RunMacro("TripGenReg", out_path, vtm_map, reg_coeffs, forecast, period)
            RunMacro("P-A Balance and External Generation", out_path, vtm_map, voef_table, forecast, period)
            RunMacro ("GravityDist", out_path, vtm_map, dist_coeffs, fric_facs, forecast, period)
            RunMacro("BackHomePTstoVTs", out_path, vtm_map, voef_table, forecast, period)
            RunMacro("Assignment", out_path, vtm_map, forecast, period, dist_coeffs, conv)
            
            //Run the subarea process and the criticality process if those checkboxes were checked
            if rn_sa = 1 then RunMacro("Subarea", vtm_map, period, dist_coeffs, out_path, rn_nc, nMC, conv)
            
            end
        
        //End the Model so the user can view the outputs
        Return()
    	endItem

endDbox

//Subarea and Network Criticality Sub-Dialog Box, is opened from the Opening Dialog BBx, and, Upon Closing, Returns to the Opening Dialog Box
Dbox "Subarea" (rn_sa, rn_nc, nMC) Title: "SUBAREA PROCEDURE AND NETWORK CRITICALITY SIMULATIONS"
            
    Checkbox 1, 0.5 prompt: "Apply a Subarea" variable: rn_sa
            
    Checkbox 1, 2 prompt: "Run Network Criticality" variable: rn_nc
        
    Text 1, 3.5 Variable: "No. of Monte Carlo Simulations for Network Criticality:"
    Edit Integer 58, 3.5, 15, 1 variable: nMC

    //Escape button to close the dialog box without specifications
	Button "Escape" 1, 5.5, 15 do
		Return()
		endItem

    //Button to close the dialog box and return to the Model execution dialog box with the new specifications
	Button "Return to Model Dialog Box" 48, 5.5, 25 do
		Return()
		endItem
endDbox