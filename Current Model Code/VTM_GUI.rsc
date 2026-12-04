Macro "The VTM"

	RunDbox("VTTravelModel")

endMacro

//**************************OPENING DIALOG BOXES****************************//

//Introduces the Model, allows the user to identify input tables and set relevant parameters, then calls the appropriate macros in the appropriate order
Dbox "VTTravelModel" Title: "The Vermont Travel Model - Inputs"

	//On opening, load the model folder used last time (or the default if none has been saved)
	Init do
		if model_dir = null then model_dir = RunMacro("VTM Load Model Dir")
		endItem

	//Model folder: the folder that contains "GIS Files", "Input Files", "Growth Forecasts" and "Output"
	Text 1, 2.5 Variable: "Model folder:"
	Edit Text 15, 2.5, 40, 1 variable: model_dir
	Button "Browse..." 57, 2.5, 12 do
		chosen = RunMacro("VTM Choose Model Dir", model_dir)
		if chosen <> null then model_dir = chosen
		endItem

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

        //Check the model folder before running. If anything is missing, show what and leave the dialog open.
        model_dir = RunMacro("VTM Clean Path", model_dir)
        dir_msg = RunMacro("VTM Check Model Dir", model_dir)
        if dir_msg <> null then do
            ShowMessage(dir_msg)
            end
        else do
            RunMacro("VTM Save Model Dir", model_dir)
            RunMacro("VTM Run Model", model_dir, period, conv, rn_sa, rn_nc, nMC)
            //End the Model so the user can view the outputs
            Return()
            end
        endItem

endDbox

//Runs all model years. Called from the Run button once the model folder has been checked.
Macro "VTM Run Model" (model_dir, period, conv, rn_sa, rn_nc, nMC)

        //Path specs (all relative to the model folder chosen in the dialog box)
        new_path = model_dir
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

endMacro

//**************************MODEL FOLDER HELPERS****************************//

//Default model folder, used when no folder has been saved yet. set_model_paths.py can update this line.
Macro "VTM Default Model Dir"
	Return("C:\\Vermont Model\\June 2026 Lamoille")
endMacro

//The last-used model folder is saved in VTM_ModelDir.txt next to the compiled UI database
Macro "VTM Settings File"
	ui = GetInterface()
	if ui = null then Return(null)
	parts = SplitPath(ui)
	Return(parts[1] + parts[2] + "VTM_ModelDir.txt")
endMacro

Macro "VTM Load Model Dir"
	dir = null
	settings = RunMacro("VTM Settings File")
	if settings <> null then do
		if GetFileInfo(settings) <> null then do
			f = OpenFile(settings, "r")
			if not FileAtEOF(f) then dir = Trim(ReadLine(f))
			CloseFile(f)
			end
		end
	if dir = null or dir = "" then dir = RunMacro("VTM Default Model Dir")
	Return(dir)
endMacro

Macro "VTM Save Model Dir" (dir)
	settings = RunMacro("VTM Settings File")
	if settings = null then Return()
	f = OpenFile(settings, "w")
	WriteLine(f, dir)
	CloseFile(f)
endMacro

Macro "VTM Choose Model Dir" (current)
	opts = null
	if current <> null then do
		if GetDirectoryInfo(current, "Directory") <> null then opts = {{"Initial Directory", current}}
		end
	on escape do
		Return(null)
		end
	dir = ChooseDirectory("Choose the Vermont Travel Model folder (contains GIS Files and Input Files)", opts)
	Return(RunMacro("VTM Clean Path", dir))
endMacro

//Trim spaces and any trailing backslash so paths can be built as model_dir + "\\..."
Macro "VTM Clean Path" (dir)
	if dir = null then Return(null)
	dir = Trim(dir)
	while Len(dir) > 3 and Right(dir, 1) = "\\" do
		dir = Left(dir, Len(dir) - 1)
		end
	Return(dir)
endMacro

//Returns null if the model folder looks complete, otherwise a message listing what is missing
Macro "VTM Check Model Dir" (dir)
	if dir = null or dir = "" then Return("Please choose the model folder.")
	if GetDirectoryInfo(dir, "Directory") = null then Return("The model folder does not exist:\n" + dir)

	required = {"\\GIS Files\\The Vermont Travel Model.map"}
	for yr in {"2009", "2022"} do
		required = required + {"\\Input Files\\VTM VO_EF Table" + yr + ".bin"}
		required = required + {"\\Input Files\\VTM Trip Rate Table" + yr + ".bin"}
		required = required + {"\\Input Files\\RegressionCoefficients" + yr + ".bin"}
		required = required + {"\\Input Files\\TripDistImpedanceSpecs" + yr + ".bin"}
		required = required + {"\\Input Files\\LDFrictionFactors" + yr + ".bin"}
		required = required + {"\\Input Files\\HHTypeByTown_" + yr + ".bin"}
		end
	required = required + {"\\Growth Forecasts\\Growth Rates.bin", "\\Growth Forecasts\\2010-2015 Growth Rates.bin"}
	missing = ""
	for i = 1 to required.length do
		if GetFileInfo(dir + required[i]) = null then missing = missing + "\n  " + required[i]
		end
	if missing <> "" then Return("These files were not found in the model folder " + dir + ":" + missing)

	//Create the Output folder if it does not exist yet
	if GetDirectoryInfo(dir + "\\Output", "Directory") = null then CreateDirectory(dir + "\\Output")
	Return(null)
endMacro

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