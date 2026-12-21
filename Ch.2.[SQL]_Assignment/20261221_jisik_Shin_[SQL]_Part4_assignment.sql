/*
===============================================================================
SQL & 데이터베이스 통합 개인과제

Part 4. 판매 실적 분석을 위한 데이터셋 구성 및 검증
===============================================================================

[과제 개요 및 실무 시나리오]
판매 거래와 제품·제품군·거래처·영업부서 정보를 결합하고 분석용 View를 구성합니다.

[과제 목표]
복수 테이블 JOIN, View 생성 및 데이터 정합성 검증

[사용 환경]
- PostgreSQL, DBeaver

[데이터베이스 준비 안내]
Part 0 SQL을 실행하여 관계형 테이블을 준비하세요.
분석 기간: 2025-04-01 이상, 2025-07-01 미만
반품을 제외한 모든 판매 거래를 분석합니다. 결제 상태는 제한하지 않습니다.
할인 등이 반영된 sale_amount를 사용하며 기존 테이블을 수정하거나 삭제하지 않습니다.

[사용 데이터]
- 원본 파일: 제약회사_제품판매_데이터.csv
- 테이블: sales, products, product_groups, customers, sales_departments

[제출 결과물]
- 문제별 SQL 코드, 실행 결과 또는 화면 캡처
- 검증 결과 및 판단 근거, 필수 설명(주석)
- 기존 Part 1~3과 동일한 GitHub 저장소에 제출

[실행 전 확인]
===============================================================================
*/

SET search_path TO public;

/* ============================================================================
문제 4-1. 판매 실적 분석을 위한 데이터셋 구성 및 검증
===============================================================================
[필수 요구사항]
1. sales를 기준으로 products, product_groups, customers, sales_departments를 결합하세요. PK와 FK를 확인하여 JOIN 조건을 작성하세요.
2. 공통 기간 및 반품 제외 조건을 적용하세요.
3. 다음 14개 컬럼을 출력하세요.
   sale_id, sale_date, product_id, product_name, product_group_name,
   sales_dept_id, sales_dept_name, customer_name, customer_type,
   customer_region, sales_type, quantity, sale_amount, payment_status
4. 조회 쿼리를 base_sales라는 View로 생성하세요.
5. View 조회 결과를 sale_date 오름차순, sale_id 오름차순으로 정렬하세요.
6. 아래 검증 항목을 SQL로 확인하세요.

[참고 SQL]
INNER JOIN, LEFT JOIN, WHERE, CREATE VIEW, COUNT(*), COUNT(DISTINCT ...), IS NULL, SUM()
===============================================================================
*/

-- 4-1. View 생성 SQL 작성
CREATE OR REPLACE VIEW base_sales AS
SELECT
	s.sale_id,
	s.sale_date,
	s.product_id,
	p.product_name,
	p_g.product_group_name,
	s.sales_dept_id,
	s_d.sales_dept_name,
	c.customer_name,
	c.customer_type,
	c.customer_region,
	s.sales_type,
	s.quantity,
	s.sale_amount,
	s.payment_status
FROM sales AS s
JOIN products AS p
	ON s.product_id = p.product_id
JOIN product_groups AS p_g
	ON p.product_group_id = p_g.product_group_id
JOIN sales_departments AS s_d
	ON s.sales_dept_id = s_d.sales_dept_id
JOIN customers AS c
	ON s.customer_id = c.customer_id
WHERE 
	s.sale_date >= '2025-04-01'
	AND s.sale_date < '2025-07-01'
	AND s.sales_type <> '반품'


-- View 조회 및 정렬 SQL 작성
SELECT * FROM base_sales
ORDER BY sale_date ASC, sale_id ASC;


-- 검증 1. 결합 전 거래 건수 (동일 기간 및 반품 제외 조건)
SELECT COUNT(sale_id) AS count_before_JOIN
FROM sales AS s
WHERE 
	s.sale_date >= '2025-04-01'
	AND s.sale_date < '2025-07-01'
	AND s.sales_type <> '반품';


-- 검증 2. 결합 후 거래 건수
SELECT COUNT(*) AS count_after_JOIN
FROM base_sales;


-- 검증 3. 전체 행 수와 고유 sale_id 개수 비교
SELECT
	COUNT(*) AS total_rows,
	COUNT(DISTINCT sale_id) AS distinct_rows
FROM base_sales;


-- 검증 4. 제품명, 제품군명, 거래처명, 영업부서명, 판매금액의 NULL 건수
SELECT
    COUNT(*) - COUNT(product_name)
        AS product_name_null_count,
    COUNT(*) - COUNT(product_group_name)
        AS product_group_name_null_count,
    COUNT(*) - COUNT(customer_name)
        AS customer_name_null_count,
    COUNT(*) - COUNT(sales_dept_name)
        AS sales_dept_name_null_count,
    COUNT(*) - COUNT(sale_amount)
        AS sale_amount_null_count
FROM base_sales;


-- 검증 5. 동일 조건의 결합 전후 판매금액 합계 비교

SELECT
	s.before_join_amount,
	SUM(sale_amount) AS after_join_amount
FROM base_sales
JOIN (
	SELECT SUM(sale_amount) AS before_join_amount
	FROM sales
	WHERE sale_date >= '2025-04-01'
    	AND sale_date < '2025-07-01'
    	AND sales_type <> '반품'
	) AS s
	ON True
GROUP BY s.before_join_amount;

/*

/* 결합 전 판매금액 합계 */
SELECT SUM(sale_amount) AS before_join_amount
FROM sales
WHERE sale_date >= '2025-04-01'
    AND sale_date < '2025-07-01'
    AND sales_type <> '반품';

/* 결합 후 판매금액 합계 */
SELECT SUM(sale_amount) AS after_join_amount
FROM base_sales;

*/


/* ============================================================================
[필수 설명 및 결과 해석]
1. 각 JOIN 키를 선택한 이유를 PK/FK 관계 중심으로 설명하세요.
답변: 
SQL에서는 서로 관련된 속성을 통해 데이터 테이블을 체계적으로 연결하고, 일관되게
관리하여 메모리 효율을 높이고 데이터 무결성도 유지한다.

PK는 테이블 내 행을 유일하게 식별하는 역할을 하는 기본키로서 중복되는 값 또는 NULL
값을 할당할 수 없다. 이러한 조건이 테이블의 무결성을 확보하는 큰 역할을 한다.

SQL에서는 분리된 두 테이블을 무결성을 유지하며 연결하기 위해서 한 쪽 테이블이 다른 
한 쪽 테이블의 PK를 참조하는 방법을 사용한다.

이러한 이유로 조회 결과의 무결성을 유지하기 위해서 아래와 같이 sales_departments
, customers, products테이블의 PK에 sales테이블의 속성을 FK로 연결했다.

	FK							   PK
	──────────────────────────────────────────────────────────────────
	sales 테이블의 sales_dept_id -> sales_departments 테이블의 sales_dept_id
	sales 테이블의 customer_id   -> cutomer 테이블의 customer_id
	sales 테이블의 product_id    -> products 테이블의 product_id

product_groups 테이블의 product_group_name 데이터를 가져오기 위해서 아래와 같이
PK/FK 연결을 하였다.

	product_groups 테이블의 (PK)product_group_id
		-> sales 테이블에 연결된 products의 (FK)product_group_id 


2. INNER JOIN 또는 LEFT JOIN 선택 이유와 분석 목적에 대한 적합성을 설명하세요.
답변: 
< INNER JOIN의 특징 및 결과 >
ON 조건에 일치하는 행을 조회하고
조건에 일치하지 않는 행은 제거된다.
조건에 일치하는 데이터를 조회하는 데 주로 활용한다.

< LEFT JOIN의 특징 및 결과 >
ON 조건에 일치하는 행을 조회하고
조건에 일치하지 않더라도 행은 유지하되 참조하는 테이블의 속성이 NULL로 채워진다.
누락 검증이나 기준 데이터를 보존하고자 할 때 주로 활용한다.

< INNER JOIN으로 쿼리를 작성한 이유 >
이번 과제에서는 PK와 FK로 사용한 속성 관계 중 누락된 데이터가 없어서 INNER JOIN과
LEFT JOIN의 결과가 같았다. 따라서 더 익숙한 INNER JOIN으로 쿼리를 작성하였다.


3. 반품 제외 이유와 반품 포함 시 판매금액의 의미를 설명하세요.
답변: 
반품 거래의 SaleAmount는 음수로 기록되어 있다.
따라서 반품을 포함하여 판매금액을 합산하면 반품으로 인한 매출 감소량 만큼 판매금액이
차감된다.

반품을 제외한 판매금액은 할인율이 반영된 판매 실적 비교를 위한 지표로서 의미가 있고,
반품을 포함한 판매금액은 순판매금액을 확인하는 의미가 있다.

본 문제는 판매 실적 분석을 하는 것이 목표이므로 반품을 제외한 판매금액을 계산한
것이라 판단했다.


4. 실제 검증 수치를 근거로 거래 누락 및 중복 여부를 판단하세요.
답변: 
거래 건수는 결합 전과 결합 후 모두 140개 행으로 동일했으며
, 고유 sale_id를 기준으로 조회한 행 개수 또한  140개 행으로 거래의 누락과 중복이
없음을 확인했다.

총거래 건수를 각 속성별 행 개수와 비교한 결과 모든 속성에서 NULL이 없음을 확인했다.

결합 전후 판매금액 합계를 대조해 봄으로써 누락 및 중복의 징후가 없음을 확인했다.


===============================================================================
*/

/*
[제출 전 확인]
[O] 5개 테이블을 정확한 키로 결합했다.
[O] 제품과 제품군의 연결 관계를 확인했다.
[O] 기간 및 반품 제외 조건과 14개 컬럼을 충족했다.
[O] base_sales를 생성하고 지정된 순서로 조회했다.
[O] 거래 단위, 중복, NULL, 판매금액 합계를 검증했다.
[O] 실제 수치와 JOIN 및 필터링 선택 근거를 설명했다.
[ ] 실행 결과 또는 화면 캡처와 SQL 파일을 GitHub에 제출했다.
*/
