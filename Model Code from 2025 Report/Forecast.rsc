Macro "Forecast" (out_path, vtm_map, period, growth_table, pass_growth, truck_growth)

	RunMacro("TCB Init")

	//Create a sub-folder in the output directory for the forecast output files
	by = 2010
	fy = by + period

	om9 = OpenMap(vtm_map, { })
	
	if period = 5 then do 

		fy_outpath = out_path + "\\" + "Update_Year_2015"

		//Get necessary info on TAZ layer
		taz_layer_info = GetLayerInfo("Vermont TAZs")
			
		//Clear fields in the TAZ layer
		Opts = null
		Opts.Input.[Dataview Set] = {taz_layer_info[10] + "|" + taz_layer_info[11], taz_layer_info[11], }
		Opts.Global.Fields = {"HHsFY","RETFY","MANFY","N_MANFY","GOVFY","EDUCFY","VT_TripsFY","VT_Truck_TripsFY","HBO_EF_AttractFY","NHB_EF_AttractFY"}
		Opts.Global.Method = "Value"
		Opts.Global.Parameter = null
		ret_value_filldat1 = RunMacro("TCB Run Operation", "Fill Dataview", Opts)
		
		//Open the table of growth rates
		per5_growth_table_spec = SplitPath(growth_table)
		per5_growth_table = per5_growth_table_spec[1] + per5_growth_table_spec[2] + "2010-2015 Growth Rates.bin"
		per5_grates_view = OpenTable("2010-2015 Growth Rates", "FFB", {per5_growth_table})
		
		//Read the columns into arrays
		county_vec = GetDataVector(per5_grates_view + "|", "County", {{"Missing as Zero", "False"}})
		retail_vec  = GetDataVector(per5_grates_view + "|", "Retail", {{"Missing as Zero", "False"}})
		manuf_vec  = GetDataVector(per5_grates_view + "|", "Manufacturing", {{"Missing as Zero", "False"}})
		nonmanuf_vec  = GetDataVector(per5_grates_view + "|", "Non-Manufacturing", {{"Missing as Zero", "False"}})
		gov_vec  = GetDataVector(per5_grates_view + "|", "Government", {{"Missing as Zero", "False"}})
		educ_vec  = GetDataVector(per5_grates_view + "|", "Education", {{"Missing as Zero", "False"}})
		pop_vec  = GetDataVector(per5_grates_view + "|", "Population", {{"Missing as Zero", "False"}})
		ef_att_vec = (retail_vec + nonmanuf_vec)/2
		
		county_arr = VectorToArray(county_vec)
		retail_arr = VectorToArray(retail_vec)
		manuf_arr = VectorToArray(manuf_vec)
		nonmanuf_arr = VectorToArray(nonmanuf_vec)
		gov_arr = VectorToArray(gov_vec)
		educ_arr = VectorToArray(educ_vec)
		pop_arr = VectorToArray(pop_vec)
		ef_att_arr = VectorToArray(ef_att_vec)
		
		//This loop creates an array of growth factors for each county by growth category and calculates the forecasted population and employment totals for the forecast year
		
		for k = 1 to county_arr.length do

			retail_gfactor = pow(1 + retail_arr[k], period)
			manuf_gfactor = pow(1 + manuf_arr[k], period)
			nonmanuf_gfactor = pow(1 + nonmanuf_arr[k], period)
			gov_gfactor = pow(1 + gov_arr[k], period)
			educ_gfactor = pow(1 + educ_arr[k], period)
			pop_gfactor = pow(1 + pop_arr[k], period)
			
			//Grow external-far attraction K_score by the average of retail and non-manufacturing growth rates
			ef_attracts = pow(1 + ef_att_arr[k], period)
			
			//Apply the growth rates to get forecast totals and fill them into the TAZ layer
			Opts = null
			Opts.Input.[Dataview Set] = {taz_layer_info[10] + "|" + taz_layer_info[11], taz_layer_info[11], "By County", "Select * where [County Code] = " + I2S(county_arr[k])}
			Opts.Global.Fields = {"RETFY","MANFY","N_MANFY","GOVFY","EDUCFY","HHsFY","HBO_EF_AttractFY", "NHB_EF_AttractFY"}
			Opts.Global.Method = "Formula"
			Opts.Global.Parameter = {"RET2009 * " + R2S(retail_gfactor), "MAN2009 * " + R2S(manuf_gfactor),"N_MAN2009 * " + R2S(nonmanuf_gfactor), "GOV2009 * " + R2S(gov_gfactor), "EDUC2009 * " + R2S(educ_gfactor), "HHs_2010 * " + R2S(pop_gfactor),"HBO_EF_Attract2010 * " + R2S(ef_attracts), "NHB_EF_Attract2010 * " + R2S(ef_attracts)}
			ret_value_filldat6 = RunMacro("TCB Run Operation", "Fill Dataview", Opts, &Ret)

			end

		end

	if period = 9 then do 

		fy_outpath = out_path + "\\" + "Update_Year_2019"

		//Get necessary info on TAZ layer
		taz_layer_info = GetLayerInfo("Vermont TAZs")
			
		//Clear fields in the TAZ layer
		Opts = null
		Opts.Input.[Dataview Set] = {taz_layer_info[10] + "|" + taz_layer_info[11], taz_layer_info[11], }
		Opts.Global.Fields = {"HHsFY","RETFY","MANFY","N_MANFY","GOVFY","EDUCFY","VT_TripsFY","VT_Truck_TripsFY","HBO_EF_AttractFY","NHB_EF_AttractFY"}
		Opts.Global.Method = "Value"
		Opts.Global.Parameter = null
		ret_value_filldat1 = RunMacro("TCB Run Operation", "Fill Dataview", Opts)
		
		//Open the table of growth rates
		per9_growth_table_spec = SplitPath(growth_table)
		per9_growth_table = per9_growth_table_spec[1] + per9_growth_table_spec[2] + "Growth Rates.bin"
		per9_grates_view = OpenTable("Growth Rates", "FFB", {per9_growth_table})
		
		//Read the columns into arrays
		county_vec = GetDataVector(per9_grates_view + "|", "County", {{"Missing as Zero", "False"}})
		retail_vec  = GetDataVector(per9_grates_view + "|", "Retail", {{"Missing as Zero", "False"}})
		manuf_vec  = GetDataVector(per9_grates_view + "|", "Manufacturing", {{"Missing as Zero", "False"}})
		nonmanuf_vec  = GetDataVector(per9_grates_view + "|", "Non-Manufacturing", {{"Missing as Zero", "False"}})
		gov_vec  = GetDataVector(per9_grates_view + "|", "Government", {{"Missing as Zero", "False"}})
		educ_vec  = GetDataVector(per9_grates_view + "|", "Education", {{"Missing as Zero", "False"}})
		pop_vec  = GetDataVector(per9_grates_view + "|", "Population", {{"Missing as Zero", "False"}})
		ef_att_vec = (retail_vec + nonmanuf_vec)/2
		
		county_arr = VectorToArray(county_vec)
		retail_arr = VectorToArray(retail_vec)
		manuf_arr = VectorToArray(manuf_vec)
		nonmanuf_arr = VectorToArray(nonmanuf_vec)
		gov_arr = VectorToArray(gov_vec)
		educ_arr = VectorToArray(educ_vec)
		pop_arr = VectorToArray(pop_vec)
		ef_att_arr = VectorToArray(ef_att_vec)
		
		//This loop creates an array of growth factors for each county by growth category and calculates the forecasted population and employment totals for the forecast year
		
		for k = 1 to county_arr.length do

			retail_gfactor = pow(1 + retail_arr[k], period)
			manuf_gfactor = pow(1 + manuf_arr[k], period)
			nonmanuf_gfactor = pow(1 + nonmanuf_arr[k], period)
			gov_gfactor = pow(1 + gov_arr[k], period)
			educ_gfactor = pow(1 + educ_arr[k], period)
			pop_gfactor = pow(1 + pop_arr[k], period)
			
			//Grow external-far attraction K_score by the average of retail and non-manufacturing growth rates
			ef_attracts = pow(1 + ef_att_arr[k], period)
			
			//Apply the growth rates to get forecast totals and fill them into the TAZ layer
			Opts = null
			Opts.Input.[Dataview Set] = {taz_layer_info[10] + "|" + taz_layer_info[11], taz_layer_info[11], "By County", "Select * where [County Code] = " + I2S(county_arr[k])}
			Opts.Global.Fields = {"RETFY","MANFY","N_MANFY","GOVFY","EDUCFY","HHsFY","HBO_EF_AttractFY", "NHB_EF_AttractFY"}
			Opts.Global.Method = "Formula"
			Opts.Global.Parameter = {"RET2009 * " + R2S(retail_gfactor), "MAN2009 * " + R2S(manuf_gfactor),"N_MAN2009 * " + R2S(nonmanuf_gfactor), "GOV2009 * " + R2S(gov_gfactor), "EDUC2009 * " + R2S(educ_gfactor), "HHs_2010 * " + R2S(pop_gfactor),"HBO_EF_Attract2010 * " + R2S(ef_attracts), "NHB_EF_Attract2010 * " + R2S(ef_attracts)}
			ret_value_filldat6 = RunMacro("TCB Run Operation", "Fill Dataview", Opts, &Ret)

			end

		end

	else if period > 12 then do

		fy_str = R2S(fy)
		fy_outpath = out_path + "\\" + "Forecast_Year_" + fy_str

		//For the 2022 "forecast", growth will occur from 2010 on
		//Get necessary info on TAZ layer
		taz_layer_info = GetLayerInfo("Vermont TAZs")
			
		//Clear fields in the TAZ layer
		Opts = null
		Opts.Input.[Dataview Set] = {taz_layer_info[10] + "|" + taz_layer_info[11], taz_layer_info[11], }
		Opts.Global.Fields = {"HHsFY","RETFY","MANFY","N_MANFY","GOVFY","EDUCFY","VT_TripsFY","VT_Truck_TripsFY","HBO_EF_AttractFY","NHB_EF_AttractFY"}
		Opts.Global.Method = "Value"
		Opts.Global.Parameter = null
		ret_value_filldat1 = RunMacro("TCB Run Operation", "Fill Dataview", Opts)
		
		//Open the table of growth rates
		grates_view = OpenTable("Growth Rates", "FFB", {growth_table})
		
		//Read the columns into arrays
		county_vec = GetDataVector(grates_view + "|", "County", {{"Missing as Zero", "False"}})
		retail_vec  = GetDataVector(grates_view + "|", "Retail", {{"Missing as Zero", "False"}})
		manuf_vec  = GetDataVector(grates_view + "|", "Manufacturing", {{"Missing as Zero", "False"}})
		nonmanuf_vec  = GetDataVector(grates_view + "|", "Non-Manufacturing", {{"Missing as Zero", "False"}})
		gov_vec  = GetDataVector(grates_view + "|", "Government", {{"Missing as Zero", "False"}})
		educ_vec  = GetDataVector(grates_view + "|", "Education", {{"Missing as Zero", "False"}})
		pop_vec  = GetDataVector(grates_view + "|", "Population", {{"Missing as Zero", "False"}})
		ef_att_vec = (retail_vec + nonmanuf_vec)/2
		
		county_arr = VectorToArray(county_vec)
		retail_arr = VectorToArray(retail_vec)
		manuf_arr = VectorToArray(manuf_vec)
		nonmanuf_arr = VectorToArray(nonmanuf_vec)
		gov_arr = VectorToArray(gov_vec)
		educ_arr = VectorToArray(educ_vec)
		pop_arr = VectorToArray(pop_vec)
		ef_att_arr = VectorToArray(ef_att_vec)
		
		//This loop creates an array of growth factors for each county by growth category and calculates the forecasted population and employment totals for the forecast year
		
		for k = 1 to county_arr.length do

			curr_set = SelectByQuery("ByCounty", "Several", "Select * where [County Code] = " + I2S(county_arr[k]), )

			if curr_set > 0 then do
			
				retail_gfactor = pow(1 + retail_arr[k], period)
				manuf_gfactor = pow(1 + manuf_arr[k], period)
				nonmanuf_gfactor = pow(1 + nonmanuf_arr[k], period)
				gov_gfactor = pow(1 + gov_arr[k], period)
				educ_gfactor = pow(1 + educ_arr[k], period)
				pop_gfactor = pow(1 + pop_arr[k], period)
				ef_attracts = pow(1 + ef_att_arr[k], period)

                //Apply the growth rates to get forecast totals and fill them into the TAZ layer
                Opts = null
                Opts.Input.[Dataview Set] = {taz_layer_info[10] + "|" + taz_layer_info[11], taz_layer_info[11], "By County", "Select * where [County Code] = " + I2S(county_arr[k])}
                Opts.Global.Fields = {"RETFY","MANFY","N_MANFY","GOVFY","EDUCFY","HHsFY","HBO_EF_AttractFY", "NHB_EF_AttractFY"}
                Opts.Global.Method = "Formula"
                Opts.Global.Parameter = {"RET2022 * " + R2S(retail_gfactor), "MAN2022 * " + R2S(manuf_gfactor),"N_MAN2022 * " + R2S(nonmanuf_gfactor), "GOV2022 * " + R2S(gov_gfactor), "EDUC2022 * " + R2S(educ_gfactor), "HHs_2022 * " + R2S(pop_gfactor),"HBO_EF_Attract2022 * " + R2S(ef_attracts), "NHB_EF_Attract2022 * " + R2S(ef_attracts)}
                ret_value_filldat6 = RunMacro("TCB Run Operation", "Fill Dataview", Opts, &Ret)

				end

			end

		end
    
    //Growth factors for external-far passenger cars and trucks
    pass_rate = pow(1 + pass_growth, period)
    truck_rate = pow(1 + truck_growth, period)
    
    //Fill forecasted trips to/from Vermont for passenger cars and trucks into the appropriate columns of the TAZ table
    //vw_set = RunMacro("TCB Create View Set", taz_layer_info[10] + "|" + taz_layer_info[11], taz_layer_info[11], "External Far", "Select * where [Dist2VT] > 30")
	vw_set = RunMacro("TCB Create View Set", taz_layer_info[10] + "|" + taz_layer_info[11], taz_layer_info[11], "External", "Select * where [Dist2VT] > 0")
    {vw, set} = SplitString(vw_set)
    expr_fld1 = CreateExpression(taz_layer_info[11], "Forecast VT Trips", "VT_Trips2022 * " + R2S(pass_rate), {{"Type", "Real"}, {"Width", 12}})
    vec1 = GetDataVector(vw_set, expr_fld1,)
    SetDataVector(vw_set, "VT_TripsFY", vec1,)
    DestroyExpression(GetFieldFullSpec(vw, expr_fld1))

	//There is not an estimating equation for external truck trips yet
    expr_fld2 = CreateExpression(taz_layer_info[11], "Forecast Truck", "VT_Truck_Trips2022 * " + R2S(truck_rate), {{"Type", "Real"}, {"Width", 12}})
    vec2 = GetDataVector(vw_set, expr_fld2,)
    SetDataVector(vw_set, "VT_Truck_TripsFY", vec2,)
    DestroyExpression(GetFieldFullSpec(vw, expr_fld2))
	
	//Close everything and void Opts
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