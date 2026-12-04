Macro "TripGenReg" (out_path, vtm_map, reg_coeffs, forecast, period, base)

	RunMacro("TCB Init")
	
	//Open the map
	om2 = OpenMap(vtm_map, { })

	//Get taz layer info
	taz_layer_info = GetLayerInfo("Vermont TAZs")
		
    if forecast = 0 then do

        //Open the table that includes the regression coefficients and create vectors from each field

	    coef_view = OpenTable("RegressionCoefficients", "FFB", {reg_coeffs},)
	    reg_coeffs_table_fields = GetTableStructure(coef_view)
	    type_vector = GetDataVector(coef_view + "|", reg_coeffs_table_fields[1][1], {{"Sort Order",{{reg_coeffs_table_fields[1][1],"Ascending"}}}})
	    constant_vector = GetDataVector(coef_view + "|", reg_coeffs_table_fields[2][1], {{"Sort Order",{{reg_coeffs_table_fields[1][1],"Ascending"}}}})
	    hhs_vector = GetDataVector(coef_view + "|", reg_coeffs_table_fields[3][1], {{"Sort Order",{{reg_coeffs_table_fields[1][1],"Ascending"}}}})
	    retails_vector = GetDataVector(coef_view + "|", reg_coeffs_table_fields[4][1], {{"Sort Order",{{reg_coeffs_table_fields[1][1],"Ascending"}}}})
	    manufs_vector = GetDataVector(coef_view + "|", reg_coeffs_table_fields[5][1], {{"Sort Order",{{reg_coeffs_table_fields[1][1],"Ascending"}}}})
	    n_manufs_vector = GetDataVector(coef_view + "|", reg_coeffs_table_fields[6][1], {{"Sort Order",{{reg_coeffs_table_fields[1][1],"Ascending"}}}})
	    govs_vector = GetDataVector(coef_view + "|", reg_coeffs_table_fields[7][1], {{"Sort Order",{{reg_coeffs_table_fields[1][1],"Ascending"}}}})
	    educ_vector = GetDataVector(coef_view + "|", reg_coeffs_table_fields[8][1], {{"Sort Order",{{reg_coeffs_table_fields[1][1],"Ascending"}}}})

	    //Evaluate regression equations for trip attraction, looping through trip types
	    t = 1
	    nTypes = type_vector.length
    
        while t <= nTypes do

            type = type_vector[t]
            constant = constant_vector[t]
            hhs_coeff = hhs_vector[t]
            retails_coeff = retails_vector[t]
            manufs_coeff = manufs_vector[t]
            n_manufs_coeff = n_manufs_vector[t]
            govs_coeff = govs_vector[t]
            educ_coeff = educ_vector[t]

            Opts = null
            Opts.Input.[Zone Set] = {taz_layer_info[10] + "|" + taz_layer_info[11], taz_layer_info[11], "Internal", "Select * where [TAZ ID] < 930"}
            Opts.Global.Method = "Regression"
            Opts.Global.Coefficients = {constant, hhs_coeff, retails_coeff, manufs_coeff, n_manufs_coeff, govs_coeff, educ_coeff}
            Opts.Field.Dependent = taz_layer_info[11] + "." + type
			if base = 2010 then do
				Opts.Field.Independents = {taz_layer_info[11] + "." + "HHs_2010", taz_layer_info[11] + "." + "RET2009", taz_layer_info[11] + "." + "MAN2009", taz_layer_info[11] + "." + "N_MAN2009", taz_layer_info[11] + "." + "GOV2009", taz_layer_info[11] + "." + "EDUC2009"}
				end
			else do
				Opts.Field.Independents = {taz_layer_info[11] + "." + "HHs_2022", taz_layer_info[11] + "." + "RET2022", taz_layer_info[11] + "." + "MAN2022", taz_layer_info[11] + "." + "N_MAN2022", taz_layer_info[11] + "." + "GOV2022", taz_layer_info[11] + "." + "EDUC2022"}
				end
			Opts.Global.[Output to Report File] = 1
			ret_value_regr = RunMacro("TCB Run Operation", "Linear Evaluation", Opts, &Ret)
            
            //Advance to the next trip type

            t_next = t + 1
            t = t_next
            
            end
        
        end
        
    else do

        //Open the table that includes the regression coefficients and create vectors from each field

	    coef_view = OpenTable("RegressionCoefficients", "FFB", {reg_coeffs},)
	    reg_coeffs_table_fields = GetTableStructure(coef_view)
	    type_vector = GetDataVector(coef_view + "|", reg_coeffs_table_fields[1][1], {{"Sort Order",{{reg_coeffs_table_fields[1][1],"Ascending"}}}})
	    constant_vector = GetDataVector(coef_view + "|", reg_coeffs_table_fields[2][1], {{"Sort Order",{{reg_coeffs_table_fields[1][1],"Ascending"}}}})
	    hhs_vector = GetDataVector(coef_view + "|", reg_coeffs_table_fields[3][1], {{"Sort Order",{{reg_coeffs_table_fields[1][1],"Ascending"}}}})
	    retails_vector = GetDataVector(coef_view + "|", reg_coeffs_table_fields[4][1], {{"Sort Order",{{reg_coeffs_table_fields[1][1],"Ascending"}}}})
	    manufs_vector = GetDataVector(coef_view + "|", reg_coeffs_table_fields[5][1], {{"Sort Order",{{reg_coeffs_table_fields[1][1],"Ascending"}}}})
	    n_manufs_vector = GetDataVector(coef_view + "|", reg_coeffs_table_fields[6][1], {{"Sort Order",{{reg_coeffs_table_fields[1][1],"Ascending"}}}})
	    govs_vector = GetDataVector(coef_view + "|", reg_coeffs_table_fields[7][1], {{"Sort Order",{{reg_coeffs_table_fields[1][1],"Ascending"}}}})
	    educ_vector = GetDataVector(coef_view + "|", reg_coeffs_table_fields[8][1], {{"Sort Order",{{reg_coeffs_table_fields[1][1],"Ascending"}}}})

	    //Evaluate regression equations for trip attraction, looping through trip types
	    t = 1
	    nTypes = type_vector.length

        while t <= nTypes do

            type = type_vector[t]
            constant = constant_vector[t]
            hhs_coeff = hhs_vector[t]
            retails_coeff = retails_vector[t]
            manufs_coeff = manufs_vector[t]
            n_manufs_coeff = n_manufs_vector[t]
            govs_coeff = govs_vector[t]
            educ_coeff = educ_vector[t]
        
            Opts = null
            Opts.Input.[Zone Set] = {taz_layer_info[10] + "|" + taz_layer_info[11], taz_layer_info[11], "Internal", "Select * where [TAZ ID] < 930"}
            Opts.Field.Dependent = taz_layer_info[11] + "." + type + "FY"
            Opts.Field.Independents = {taz_layer_info[11] + "." + "HHsFY", taz_layer_info[11] + "." + "RETFY", taz_layer_info[11] + "." + "MANFY", taz_layer_info[11] + "." + "N_MANFY", taz_layer_info[11] + "." + "GOVFY", taz_layer_info[11] + "." + "EDUCFY"}
            Opts.Global.Method = "Regression"
            Opts.Global.Coefficients = {constant, hhs_coeff, retails_coeff, manufs_coeff, n_manufs_coeff, govs_coeff, educ_coeff}
            Opts.Global.[Output to Report File] = 1

            ret_value_regrfy = RunMacro("TCB Run Operation", "Linear Evaluation", Opts, &Ret)
            
            //Advance to the next trip type
            t_next = t + 1
            t = t_next
            
            end
         
        end
	
	//Close everything and void Options
	maps = GetMapNames()
	for i = 1 to maps.length do
		CloseMap(maps[i])
		end

	vws = GetViewNames()
	for i = 1 to vws.length do
		CloseView(vws[i])
		end
		
	Opts = null

endMacro