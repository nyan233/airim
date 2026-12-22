package main

import (
	"regexp"
	"strconv"
	"strings"
	"time"
	_ "time/tzdata" // The service image does not install a zoneinfo database.

	"github.com/robfig/cron/v3"
)

var (
	fiveFields = cron.NewParser(cron.Minute | cron.Hour | cron.Dom | cron.Month | cron.Dow)
	fieldPart  = regexp.MustCompile(`^(\*|([0-9]{1,3}|[a-zA-Z]{3})(-([0-9]{1,3}|[a-zA-Z]{3}))?)(/[0-9]{1,3})?$`)
)

// robfig accepts Sunday as 0. Expand Linux ranges ending in 7 before parsing,
// keeping the step relative to the original lower bound.
func weekPart(part string) (string, error) {
	span, stride, hasStep := strings.Cut(part, "/")
	low, high, isRange := strings.Cut(span, "-")
	if !isRange && strings.TrimLeft(low, "0") == "7" {
		return "0", nil
	}
	if !isRange || strings.TrimLeft(high, "0") != "7" {
		return part, nil
	}
	start, err := strconv.Atoi(low)
	if err != nil {
		day, ok := map[string]int{"sun": 0, "mon": 1, "tue": 2, "wed": 3, "thu": 4, "fri": 5, "sat": 6}[strings.ToLower(low)]
		if !ok {
			return "", invalid("星期范围无效")
		}
		start = day
	}
	step := 1
	if hasStep {
		step, _ = strconv.Atoi(stride)
	}
	if step < 1 || start > 7 {
		return "", invalid("星期范围或步长无效")
	}
	var days []string
	for i := start; i <= 7; i += step {
		days = append(days, strconv.Itoa(i%7))
	}
	return strings.Join(days, ","), nil
}

func schedule(expr, zone string) (cron.Schedule, error) {
	fields := strings.Fields(expr)
	if len(expr) > 256 || len(fields) != 5 || strings.ContainsAny(expr, "\n\r") {
		return nil, invalid("请输入五段 crontab 表达式（分 时 日 月 星期）")
	}
	if zone == "" || zone == "Local" || len(zone) > 100 {
		return nil, invalid("请指定 IANA 时区")
	}
	loc, err := time.LoadLocation(zone)
	if err != nil {
		return nil, invalid("时区无效")
	}
	for i, field := range fields {
		parts := strings.Split(field, ",")
		for j, p := range parts {
			if !fieldPart.MatchString(p) {
				return nil, invalid("crontab 字段无效")
			}
			if _, stride, ok := strings.Cut(p, "/"); ok && strings.Trim(stride, "0") == "" {
				return nil, invalid("步长不能为零")
			}
			if i == 4 {
				parts[j], err = weekPart(p)
				if err != nil {
					return nil, err
				}
			}
		}
		fields[i] = strings.Join(parts, ",")
	}
	plan, err := fiveFields.Parse(strings.Join(fields, " "))
	if err != nil {
		return nil, invalid("crontab 取值或范围无效")
	}
	plan.(*cron.SpecSchedule).Location = loc
	return plan, nil
}

func preview(expr, zone string, at time.Time) ([]int64, error) {
	p, err := schedule(expr, zone)
	if err != nil {
		return nil, err
	}
	times := make([]int64, 0, 5)
	for range 5 {
		at = p.Next(at)
		if at.IsZero() {
			return nil, invalid("该表达式没有可用的计划时间")
		}
		times = append(times, at.UnixMilli())
	}
	return times, nil
}
